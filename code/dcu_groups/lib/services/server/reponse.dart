enum ApiStatus { ok, error }

class ApiResponse<T> {
  final ApiStatus status;
  final T? data;
  final int? statusCode;
  final String? message;

  const ApiResponse._({
    required this.status,
    this.data,
    this.statusCode,
    this.message,
  });

  bool get ok => status == ApiStatus.ok;

  factory ApiResponse.success(T data, {int? statusCode}) {
    return ApiResponse._(
      status: ApiStatus.ok,
      data: data,
      statusCode: statusCode,
    );
  }
  factory ApiResponse.ok({int? statusCode}) {
    return ApiResponse._(status: ApiStatus.ok, statusCode: statusCode);
  }

  factory ApiResponse.error({int? statusCode, String? message}) {
    return ApiResponse._(
      status: ApiStatus.error,
      statusCode: statusCode,
      message: message,
    );
  }
}
