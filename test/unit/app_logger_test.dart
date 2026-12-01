import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/core/errors/app_error.dart';
import 'package:shotti_app/core/logging/app_logger.dart';

void main() {
  group('AppLogger & AppError tests', () {
    test('AppLogger handles info, warn, error without throwing', () {
      expect(
        () => AppLogger.i('Test information message', component: 'TestUnit'),
        returnsNormally,
      );
      expect(
        () => AppLogger.w(
          'Test warning message',
          component: 'TestUnit',
          error: 'sample warning',
        ),
        returnsNormally,
      );
      expect(
        () => AppLogger.e(
          'Sensitive message: Bearer secret_token_12345 user@example.com',
          component: 'TestUnit',
          error: Exception('Sample error'),
          stackTrace: StackTrace.current,
        ),
        returnsNormally,
      );
    });

    test(
      'AppError subclasses provide human-friendly descriptions and error codes',
      () {
        const error = CameraUnavailableError(message: 'Camera device is busy');
        expect(error.code, 'CAMERA_UNAVAILABLE');
        expect(error.message, 'Camera device is busy');
        expect(error.actionHint, isNotNull);
        expect(error.toString(), contains('CAMERA_UNAVAILABLE'));

        const unknown = UnknownAppError();
        expect(unknown.code, 'UNKNOWN_ERROR');
        expect(unknown.message, contains('unexpected error'));
      },
    );
  });
}
