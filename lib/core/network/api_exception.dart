import 'package:dio/dio.dart';

enum ApiErrorType {
  network,
  timeout,
  unauthorized,
  forbidden,
  notFound,
  conflict,
  validation,
  server,
  cancelled,
  unknown,
}

/// Typed error raised by [ApiClient] for every failed request.
class ApiException implements Exception {
  const ApiException(this.type, {this.message, this.statusCode, this.data});

  final ApiErrorType type;
  final String? message;
  final int? statusCode;
  final Object? data;

  bool get isConnectivity =>
      type == ApiErrorType.network || type == ApiErrorType.timeout;

  /// Text safe to show a cashier.
  String get userMessage => switch (type) {
    ApiErrorType.network =>
      'Could not reach ALALAY. Check the internet connection and try again.',
    ApiErrorType.timeout => 'ALALAY took too long to answer. Try again.',
    ApiErrorType.unauthorized => 'Your session has ended. Sign in again.',
    ApiErrorType.forbidden => 'This account is not allowed to do that.',
    ApiErrorType.notFound => 'The record was not found.',
    ApiErrorType.conflict => message ?? 'This record already exists.',
    ApiErrorType.validation => message ?? 'Some values were not accepted.',
    ApiErrorType.server => 'ALALAY had a problem. Try again in a moment.',
    ApiErrorType.cancelled => 'The request was cancelled.',
    ApiErrorType.unknown => 'Something went wrong. Try again.',
  };

  factory ApiException.fromDio(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const ApiException(ApiErrorType.timeout);
      case DioExceptionType.connectionError:
        return const ApiException(ApiErrorType.network);
      case DioExceptionType.cancel:
        return const ApiException(ApiErrorType.cancelled);
      case DioExceptionType.badCertificate:
        return const ApiException(
          ApiErrorType.network,
          message: 'The server certificate is not trusted.',
        );
      case DioExceptionType.badResponse:
        return ApiException.fromStatus(
          e.response?.statusCode,
          e.response?.data,
        );
      case DioExceptionType.unknown:
        // Socket errors (no route, DNS failure) arrive here on some platforms.
        return ApiException(ApiErrorType.network, message: e.message);
    }
  }

  factory ApiException.fromStatus(int? status, Object? data) {
    final serverMessage = _extractMessage(data);
    final type = switch (status) {
      400 || 422 => ApiErrorType.validation,
      401 => ApiErrorType.unauthorized,
      403 => ApiErrorType.forbidden,
      404 => ApiErrorType.notFound,
      409 => ApiErrorType.conflict,
      final int s when s >= 500 => ApiErrorType.server,
      _ => ApiErrorType.unknown,
    };
    return ApiException(
      type,
      message: serverMessage,
      statusCode: status,
      data: data,
    );
  }

  static String? _extractMessage(Object? data) {
    if (data is Map) {
      final m = data['message'] ?? data['error'];
      if (m is String && m.trim().isNotEmpty) return m.trim();
    }
    return null;
  }

  @override
  String toString() => 'ApiException($type, status: $statusCode)';
}
