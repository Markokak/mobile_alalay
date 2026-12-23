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

/// Typed error raised by [ApiClient] for every failed request. The words
/// shown to the cardholder come from the language files
/// (`AppLocalizations.apiError`), not from here.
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

  /// 401 codes that mean this phone is no longer signed in. Another 401 (a
  /// wrong PIN) must not end the session.
  static const sessionEndedCodes = {
    'AUTH_REQUIRED',
    'TOKEN_EXPIRED',
    'TOKEN_INVALID',
    signedOutOtherPhone,
    accountDeactivated,
  };

  /// The account was activated on another phone since.
  static const signedOutOtherPhone = 'SIGNED_OUT_OTHER_PHONE';

  /// The office turned the account off.
  static const accountDeactivated = 'ACCOUNT_DEACTIVATED';

  bool get endsSession =>
      type == ApiErrorType.unauthorized &&
      (code == null || sessionEndedCodes.contains(code));

  /// The PIN was last entered too long ago.
  bool get asksForPin => code == 'PIN_REQUIRED';

  bool get isConnectivity =>
      type == ApiErrorType.network || type == ApiErrorType.timeout;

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
          message: 'Server certificate not trusted',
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
