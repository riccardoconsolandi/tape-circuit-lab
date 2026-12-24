import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tape_circuit_lab/design_system/backend_messages.dart';
import 'package:tape_circuit_lab/design_system/error_text.dart';

void main() {
  test('shows the backend reason instead of the HTTP exception', () {
    final request = RequestOptions(path: '/x');
    final refused = DioException(
      requestOptions: request,
      response: Response(
        requestOptions: request,
        statusCode: 422,
        data: {'error': 'C1: terminal outside usable area'},
      ),
    );
    expect(errorText(refused), 'C1: terminal outside usable area');
    expect(
      errorText(DioException(requestOptions: request, message: 'no network')),
      'no network',
    );
    final gone = errorText(
      DioException.connectionError(requestOptions: request, reason: 'refused'),
    );
    expect(gone, engineGone);
    expect(backendText('it', gone), startsWith('Il motore locale'));
    expect(errorText(StateError('x')), 'x');
    expect(
      backendText('it', 'value: Invalid component value'),
      'value: Valore del componente non valido',
    );
  });
}
