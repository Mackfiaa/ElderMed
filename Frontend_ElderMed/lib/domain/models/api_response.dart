/// Standard FastAPI JSON response envelope from PRD Section 7:
/// `{ code, message, data, request_id }`
class ApiResponse<T> {
  const ApiResponse({
    required this.code,
    required this.message,
    this.data,
    this.requestId,
  });

  final int code;
  final String message;
  final T? data;
  final String? requestId;

  bool get isSuccess => code >= 200 && code < 300;

  factory ApiResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Object? raw)? fromData,
  ) {
    return ApiResponse<T>(
      code: (json['code'] as num?)?.toInt() ?? 200,
      message: json['message'] as String? ?? '',
      data: fromData != null ? fromData(json['data']) : json['data'] as T?,
      requestId: json['request_id'] as String?,
    );
  }

  Map<String, dynamic> toJson(Object? Function(T value)? toData) {
    return {
      'code': code,
      'message': message,
      'data': data != null && toData != null ? toData(data as T) : data,
      if (requestId != null) 'request_id': requestId,
    };
  }
}
