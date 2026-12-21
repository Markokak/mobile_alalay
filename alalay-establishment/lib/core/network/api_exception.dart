import 'package:dio/dio.dart';

enum ApiErrorType {
  network,
  timeout,
  unauthorized,
  forbidden,
  notFound,
  conflict,
  validation,
  locked,
  rateLimited,
  server,
  cancelled,
  unknown,
}

/// Typed error raised by [ApiClient] for every failed request.
class ApiException implements Exception {
  const ApiException(
    this.type, {
    this.message,
    this.code,
    this.details,
    this.statusCode,
    this.data,
  });

  final ApiErrorType type;
  final String? message;

  /// Machine-readable code from the server body
  /// `{ "error": { "code", "message", "details" } }`, e.g. `PIN_INVALID`.
  final String? code;
  final Map<String, dynamic>? details;
  final int? statusCode;
  final Object? data;

  /// 401 codes that mean the session token is missing, expired or invalid.
  /// Other 401s (wrong PIN, wrong password) must not end the session.
  static const sessionEndedCodes = {
    'AUTH_REQUIRED',
    'TOKEN_EXPIRED',
    'TOKEN_INVALID',
  };

  bool get endsSession =>
      type == ApiErrorType.unauthorized &&
      (code == null || sessionEndedCodes.contains(code));

  bool get isConnectivity =>
      type == ApiErrorType.network || type == ApiErrorType.timeout;

  /// Text safe to show a cashier.
  String get userMessage => switch (type) {
    ApiErrorType.network =>
      'Could not reach ALALAY. Check the internet connection and try again.',
    ApiErrorType.timeout => 'ALALAY took too long to answer. Try again.',
    ApiErrorType.unauthorized =>
      endsSession
          ? 'Your session has ended. Sign in again.'
          : message ?? 'The details were not accepted.',
    ApiErrorType.forbidden =>
      message ?? 'This account is not allowed to do that.',
    ApiErrorType.notFound => message ?? 'The record was not found.',
    ApiErrorType.locked =>
      message ?? 'Too many wrong tries. Wait and try again.',
    ApiErrorType.rateLimited =>
      'Too many requests. Wait a moment and try again.',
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
    final error = _errorBody(data);
    final type = switch (status) {
      400 || 413 || 415 || 422 => ApiErrorType.validation,
      401 => ApiErrorType.unauthorized,
      403 => ApiErrorType.forbidden,
      404 => ApiErrorType.notFound,
      409 => ApiErrorType.conflict,
      423 => ApiErrorType.locked,
      429 => ApiErrorType.rateLimited,
      final int s when s >= 500 => ApiErrorType.server,
      _ => ApiErrorType.unknown,
    };
    final message = error?['message'];
    final code = error?['code'];
    final details = error?['details'];
    return ApiException(
      type,
      message: message is String && message.trim().isNotEmpty
          ? message.trim()
          : null,
      code: code is String ? code : null,
      details: details is Map<String, dynamic> ? details : null,
      statusCode: status,
      data: data,
    );
  }

  /// The `error` object of the server's error body, if present.
  static Map<String, dynamic>? _errorBody(Object? data) {
    if (data is Map && data['error'] is Map<String, dynamic>) {
      return data['error'] as Map<String, dynamic>;
    }
    return null;
  }

  @override
  String toString() => 'ApiException($type, status: $statusCode, code: $code)';
}
