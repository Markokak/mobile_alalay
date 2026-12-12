import 'package:dio/dio.dart';

import '../storage/local_storage_service.dart';

/// Attaches the session JWT from secure storage to every request and reports
/// 401 responses so the app can end the session.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({required this.storage, required this.onUnauthorized});

  final LocalStorageService storage;

  /// Called once per 401 response.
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
    if (err.response?.statusCode == 401) {
      onUnauthorized();
    }
    handler.next(err);
  }
}
