class ApiException implements Exception {
  final String message;
  final int? status;

  const ApiException({required this.message, this.status});

  @override
  String toString() => message;
}
