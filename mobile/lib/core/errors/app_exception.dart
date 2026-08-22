/// Typed exception hierarchy for clean error recovery across layers.
class AppException implements Exception {
  const AppException({
    required this.message,
    this.code = 'UNKNOWN_ERROR',
    this.statusCode,
  });

  final String message;
  final String code;
  final int? statusCode;

  @override
  String toString() => 'AppException($code): $message';
}

class NetworkException extends AppException {
  const NetworkException([String message = 'Unable to reach FinPay servers. Check your connection.'])
      : super(message: message, code: 'NETWORK_ERROR');
}

class AuthException extends AppException {
  const AuthException(String message, {String code = 'AUTH_ERROR'})
      : super(message: message, code: code, statusCode: 401);
}

class ValidationException extends AppException {
  const ValidationException(String message)
      : super(message: message, code: 'VALIDATION_ERROR', statusCode: 400);
}
