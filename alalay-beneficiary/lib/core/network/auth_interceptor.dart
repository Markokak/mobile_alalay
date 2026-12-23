import 'package:dio/dio.dart';

import '../storage/local_storage_service.dart';
import 'api_exception.dart';

/// Attaches the session JWT from secure storage to every request and reports
/// the answers that end the session or ask for the PIN.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({required this.storage, required this.onAuthError});

  final LocalStorageService storage;

  /// Called for each of those answers (not for a wrong PIN).
  final void Function(ApiException error) onAuthError;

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
    if (response != null) {
      final error = ApiException.fromStatus(response.statusCode, response.data);
      if (error.endsSession || error.asksForPin) onAuthError(error);
    }
    handler.next(err);
  }
}
