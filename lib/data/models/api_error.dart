class ApiError {
  final int status;
  final String message;

  const ApiError({required this.status, required this.message});

  factory ApiError.fromJson(Map<String, dynamic> json) {
    return ApiError(
      status: (json['status'] as num?)?.toInt() ?? 0,
      message: json['message'] as String? ?? 'Naməlum xəta',
    );
  }
}
