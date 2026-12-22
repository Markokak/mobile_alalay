import 'api_exception.dart';

/// Runs [parse] on a server answer and turns shape errors into an
/// [ApiException], so screens only ever handle one error type.
T parseResponse<T>(T Function() parse) {
  try {
    return parse();
  } on ApiException {
    rethrow;
  } on Object {
    throw const ApiException(
      ApiErrorType.server,
      message: 'The ALALAY server sent an answer this app could not read.',
    );
  }
}
