import 'package:dio/dio.dart';

/// A backend error turned into something screens can show directly, instead
/// of every screen having to know Dio's exception shape.
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  factory ApiException.fromDioException(DioException error) {
    final data = error.response?.data;
    if (data is Map && data['detail'] is String) {
      return ApiException(data['detail'] as String, statusCode: error.response?.statusCode);
    }
    // A list: a 422 from request validation (`[{loc, msg, ...}]`), or from the
    // backup restore (`[String, ...]`) -- one line each, rather than "Unexpected error."
    if (data is Map && data['detail'] is List && (data['detail'] as List).isNotEmpty) {
      final lines = (data['detail'] as List).map(
        (item) => item is Map && item['msg'] is String ? item['msg'] as String : item.toString(),
      );
      return ApiException(lines.join('\n'), statusCode: error.response?.statusCode);
    }
    if (error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout) {
      return const ApiException('Could not reach the server.');
    }
    // A self-signed or otherwise unverifiable certificate: say what to do, since
    // Dio's own message here is empty.
    if (error.type == DioExceptionType.badCertificate) {
      return const ApiException(
        "The server's certificate could not be verified. "
        'If it is self-signed, turn on the self-signed certificates setting.',
      );
    }
    final status = error.response?.statusCode;
    // A proxy or server failure comes back as HTML or plain text, never a
    // `detail`, so Dio's internal wording would reach the person as-is.
    if (status != null && status >= 500) {
      return ApiException(
        'The server had a problem (HTTP $status). Try again later.',
        statusCode: status,
      );
    }
    return ApiException(error.message ?? 'Unexpected error.', statusCode: status);
  }

  final String message;
  final int? statusCode;

  bool get isUnauthorized => statusCode == 401;
  bool get isNotFound => statusCode == 404;
  bool get isConflict => statusCode == 409;

  @override
  String toString() => message;
}
