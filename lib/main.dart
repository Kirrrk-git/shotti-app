import 'dart:async';
import 'dart:io';

import 'package:device_preview/device_preview.dart';
import 'package:device_preview/presets.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shotti_app/app/app.dart';
import 'package:shotti_app/core/bootstrap/app_bootstrap.dart';
import 'package:shotti_app/core/logging/app_logger.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

// Realme 10 usable app viewport (excluding status/navigation bars):
// 360x720 logical dp (1080x2160 at 3.0x, 2:1 ratio) instead of 360x800 full panel.
const DevicePreset _realme10Preset = DevicePreset(
  id: 'realme-10-viewport',
  name: 'Realme 10 (Viewport)',
  brand: 'realme',
  year: 2022,
  platform: TargetPlatform.android,
  portraitSize: Size(360, 720),
  devicePixelRatio: 3.0,
  portraitPadding: EdgeInsets.zero,
  landscapePadding: EdgeInsets.zero,
  portraitKeyboardHeight: 336,
  landscapeKeyboardHeight: 252,
);

Future<void> main() async {
  final isDesktop =
      !kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS);
  const forcePreview = bool.fromEnvironment('DEVICE_PREVIEW');
  final enablePreview = !kReleaseMode && (isDesktop || forcePreview);

  if (enablePreview) {
    DevicePreview.enable(enabled: true, padding: const EdgeInsets.all(16));
  } else {
    WidgetsFlutterBinding.ensureInitialized();
  }

  // Desktop SQLite FFI initialization
  if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  // App-level error handling without exposing private data
  FlutterError.onError = (details) {
    AppLogger.e(
      'Flutter error caught: ${details.exceptionAsString()}',
      component: 'FlutterError',
      error: details.exception,
      stackTrace: details.stack,
    );
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    AppLogger.e(
      'Platform dispatcher error: $error',
      component: 'PlatformDispatcher',
      error: error,
      stackTrace: stack,
    );
    return true;
  };

  // Warm up Firebase, preferences, and splash video concurrently so the
  // first splash frame renders immediately without blocking startup.
  AppBootstrap.start();
  AppLogger.i('Shotti app initialized', component: 'Bootstrap');

  runApp(const ProviderScope(child: ShottiApp()));

  if (enablePreview) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(DevicePreview.maybeController?.applyPreset(_realme10Preset));
    });
  }
}
