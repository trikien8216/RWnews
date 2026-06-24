sealed class ApiException implements Exception {
  const ApiException();
}

class NetworkException extends ApiException {
  final String message;
  const NetworkException(this.message);

  @override
  String toString() => 'NetworkException: $message';
}

class ServerException extends ApiException {
  final int statusCode;
  final String code;
  const ServerException({required this.statusCode, required this.code});

  @override
  String toString() => 'ServerException($statusCode): $code';
}

class NotFoundException extends ApiException {
  const NotFoundException();

  @override
  String toString() => 'NotFoundException';
}
