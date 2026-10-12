class ApiException implements Exception {
  final String message;
  final int? status;

  /// Backend security code, e.g. `SESSION_REPLACED`.
  final String? code;

  const ApiException({required this.message, this.status, this.code});

  bool get isSessionReplaced => code == 'SESSION_REPLACED';

  @override
  String toString() => message;
}
