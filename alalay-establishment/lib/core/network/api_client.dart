import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/data/auth_repository.dart';
import '../config/app_config.dart';
import '../storage/local_storage_service.dart';
import 'api_exception.dart';
import 'auth_interceptor.dart';
import 'demo_api_adapter.dart';

final demoModeProvider = Provider<bool>((ref) => AppConfig.demoMode);

/// Thin typed wrapper over [Dio]. Every failure surfaces as [ApiException].
class ApiClient {
  ApiClient(this._dio);

  factory ApiClient.create({
    required LocalStorageService storage,
    required void Function() onUnauthorized,
    String baseUrl = AppConfig.apiBaseUrl,
    bool demoMode = AppConfig.demoMode,
  }) {
    final dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: AppConfig.connectTimeout,
        receiveTimeout: AppConfig.receiveTimeout,
        sendTimeout: AppConfig.sendTimeout,
        responseType: ResponseType.json,
        headers: const {'Accept': 'application/json'},
      ),
    );
    if (demoMode) dio.httpClientAdapter = EstablishmentDemoApiAdapter();
    dio.interceptors.addAll([
      AuthInterceptor(storage: storage, onUnauthorized: onUnauthorized),
      RetryInterceptor(dio),
    ]);
    // No logging interceptor: request URLs and bodies can hold raw ID numbers.
    return ApiClient(dio);
  }

  final Dio _dio;

  Future<T> get<T>(String path, {Map<String, dynamic>? query}) =>
      _send(() => _dio.get<T>(path, queryParameters: query));

  /// [body] is sent as JSON, or as `multipart/form-data` when it is a
  /// [FormData].
  Future<T> post<T>(String path, {Object? body}) =>
      _send(() => _dio.post<T>(path, data: body));

  /// Absolute URL for a server path, used for authenticated image loads.
  /// A path starting with `/` is taken from the server root (the server
  /// returns `/v1/...` paths), anything else is relative to the base URL.
  String resolve(String pathOrUrl) {
    if (pathOrUrl.startsWith('http')) return pathOrUrl;
    final base = _dio.options.baseUrl;
    if (pathOrUrl.startsWith('/')) {
      return Uri.parse(base).resolve(pathOrUrl).toString();
    }
    final sep = base.endsWith('/') ? '' : '/';
    return '$base$sep$pathOrUrl';
  }

  Future<T> _send<T>(Future<Response<T>> Function() request) async {
    try {
      final response = await request();
      return response.data as T;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}

/// Retries idempotent requests on timeouts and connection errors with a
/// short exponential back-off.
class RetryInterceptor extends Interceptor {
  RetryInterceptor(this._dio, {this.maxRetries = AppConfig.maxRetries});

  final Dio _dio;
  final int maxRetries;

  static const _attemptKey = 'retry_attempt';

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final attempt = (options.extra[_attemptKey] as int?) ?? 0;
    final retriable =
        options.method.toUpperCase() == 'GET' &&
        (err.type == DioExceptionType.connectionTimeout ||
            err.type == DioExceptionType.receiveTimeout ||
            err.type == DioExceptionType.connectionError);

    if (!retriable || attempt >= maxRetries) {
      handler.next(err);
      return;
    }

    await Future<void>.delayed(Duration(milliseconds: 400 * (1 << attempt)));
    options.extra[_attemptKey] = attempt + 1;
    try {
      final response = await _dio.fetch<dynamic>(options);
      handler.resolve(response);
    } on DioException catch (e) {
      handler.next(e);
    }
  }
}

final apiClientProvider = Provider<ApiClient>((ref) {
  final storage = ref.watch(localStorageProvider);
  return ApiClient.create(
    storage: storage,
    demoMode: ref.watch(demoModeProvider),
    onUnauthorized: () {
      // Read lazily: the session provider depends on this client.
      unawaited(ref.read(authSessionProvider.notifier).handleUnauthorized());
    },
  );
});
