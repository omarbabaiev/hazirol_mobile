class ApiError {
  final int? status;
  final String message;

  const ApiError({
    this.status,
    required this.message,
  });

  factory ApiError.fromJson(Map<String, dynamic> json) {
    return ApiError(
      status: json['status'] as int?,
      message: (json['message'] as String?)?.trim().isNotEmpty == true
          ? json['message'] as String
          : 'Xəta baş verdi',
    );
  }
}
