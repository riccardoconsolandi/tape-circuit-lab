import 'package:dio/dio.dart';

/// Shown when the backend cannot be reached at all.
const engineGone =
    'The local engine is not responding. Accepted changes are saved: quit and reopen TAPE Circuit Lab.';

/// The backend's reason for a refusal, not the transport exception around it.
String errorText(Object error) {
  if (error is DioException) {
    final data = error.response?.data;
    if (data is Map && data['error'] != null) {
      return '${data['error']}'.replaceFirst('Bad state: ', '');
    }
    if (error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout) {
      return engineGone;
    }
    return error.message ?? error.toString();
  }
  return error.toString().replaceFirst('Bad state: ', '');
}
