import 'package:dio/dio.dart';

import '../storage/local_storage_service.dart';
import 'api_exception.dart';

/// Attaches the session JWT from secure storage to every request and reports
/// 401 responses that mean the session ended (not a wrong PIN or password).
class AuthInterceptor extends Interceptor {
  AuthInterceptor({required this.storage, required this.onUnauthorized});

  final LocalStorageService storage;

  /// Called once per 401 response that ends the session.
  final void Function() onUnauthorized;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await storage.readSessionToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final response = err.response;
    if (response?.statusCode == 401 &&
        ApiException.fromStatus(401, response?.data).endsSession) {
      onUnauthorized();
    }
    handler.next(err);
  }
}
