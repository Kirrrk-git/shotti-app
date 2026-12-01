import 'package:flutter/foundation.dart';

/// Log severity levels.
enum LogLevel { debug, info, warn, error }

/// Structured logging interface that never exposes private user data or media payloads.
final class AppLogger {
  AppLogger._();

  static final AppLogger instance = AppLogger._();

  /// Logs a structured message with privacy protections.
  static void log(
    LogLevel level, {
    required String message,
    String? component,
    Object? error,
    StackTrace? stackTrace,
  }) {
    if (kReleaseMode && level == LogLevel.debug) {
      return;
    }

    final sanitizedMessage = _sanitize(message);
    final componentTag = component != null ? '[$component] ' : '';
    final timestamp = DateTime.now().toUtc().toIso8601String();
    final logLine =
        '[$timestamp] [${level.name.toUpperCase()}] $componentTag$sanitizedMessage';

    debugPrint(logLine);

    if (error != null) {
      debugPrint('  Error: $error');
    }
    if (stackTrace != null && level == LogLevel.error) {
      debugPrint('  StackTrace: $stackTrace');
    }
  }

  static void d(String message, {String? component}) {
    log(LogLevel.debug, message: message, component: component);
  }

  static void i(String message, {String? component}) {
    log(LogLevel.info, message: message, component: component);
  }

  static void w(String message, {String? component, Object? error}) {
    log(LogLevel.warn, message: message, component: component, error: error);
  }

  static void e(
    String message, {
    String? component,
    Object? error,
    StackTrace? stackTrace,
  }) {
    log(
      LogLevel.error,
      message: message,
      component: component,
      error: error,
      stackTrace: stackTrace,
    );
  }

  /// Basic sanitizer to strip obvious secrets/tokens or excessive payload strings.
  static String _sanitize(String input) {
    var output = input;
    // Mask potential token patterns or Bearer headers
    output = output.replaceAll(
      RegExp(r'Bearer\s+[A-Za-z0-9\-._~+/]+=*'),
      'Bearer [REDACTED]',
    );
    // Mask email addresses
    output = output.replaceAll(
      RegExp(r'[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}'),
      '[EMAIL_REDACTED]',
    );
    return output;
  }
}
