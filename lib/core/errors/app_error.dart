/// Typed application errors with user-friendly descriptions and error codes.
sealed class AppError implements Exception {
  const AppError({
    required this.code,
    required this.message,
    this.actionHint,
    this.originalError,
  });

  /// Machine-readable code for metrics/debugging (e.g. CAMERA_PERMISSION_DENIED).
  final String code;

  /// Human-friendly description suitable for presentation.
  final String message;

  /// Optional recommended next action for the user (e.g. "Open app settings").
  final String? actionHint;

  /// Optional underlying error/exception for developer inspection.
  final Object? originalError;

  @override
  String toString() =>
      'AppError($code): $message${actionHint != null ? ' ($actionHint)' : ''}';
}

/// Generic unknown or unhandled application error.
final class UnknownAppError extends AppError {
  const UnknownAppError({
    super.code = 'UNKNOWN_ERROR',
    super.message = 'An unexpected error occurred. Please try again.',
    super.actionHint = 'Try restarting the screen.',
    super.originalError,
  });
}

/// Navigation or route finding failure.
final class RouteNotFoundError extends AppError {
  const RouteNotFoundError({
    super.code = 'ROUTE_NOT_FOUND',
    super.message = 'The requested screen could not be found.',
    super.actionHint = 'Return to the home screen.',
  });
}

/// Camera hardware or preview failure.
final class CameraUnavailableError extends AppError {
  const CameraUnavailableError({
    super.code = 'CAMERA_UNAVAILABLE',
    required super.message,
    super.actionHint =
        'Check camera permissions or verify no other app is using the camera.',
    super.originalError,
  });
}

/// Media or photo import failure.
final class MediaImportError extends AppError {
  const MediaImportError({
    super.code = 'MEDIA_IMPORT_FAILED',
    required super.message,
    super.actionHint = 'Select a standard image file (JPEG or PNG).',
    super.originalError,
  });
}
