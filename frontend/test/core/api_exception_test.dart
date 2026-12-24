import 'package:dinatos_frontend/core/api_exception.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

DioException _error(DioExceptionType type, {int? status, Object? data, String? message}) {
  final options = RequestOptions(path: '/x');
  return DioException(
    requestOptions: options,
    type: type,
    message: message,
    response: status == null
        ? null
        : Response<Object?>(requestOptions: options, statusCode: status, data: data),
  );
}

void main() {
  test('a server failure says what happened, not Dio\'s internal wording', () {
    final error = ApiException.fromDioException(
      _error(
        DioExceptionType.badResponse,
        status: 502,
        data: '<html>Bad gateway</html>',
        message: 'Http status error [502]',
      ),
    );
    expect(error.message, 'The server had a problem (HTTP 502). Try again later.');
    expect(error.statusCode, 502);
  });

  test('a certificate that cannot be verified points at the self-signed setting', () {
    final error = ApiException.fromDioException(_error(DioExceptionType.badCertificate));
    expect(error.message, contains('self-signed'));
  });

  test('a detail from the server is still shown as it is', () {
    final error = ApiException.fromDioException(
      _error(DioExceptionType.badResponse, status: 409, data: {'detail': 'already exists'}),
    );
    expect(error.message, 'already exists');
    expect(error.isConflict, isTrue);
  });
}
