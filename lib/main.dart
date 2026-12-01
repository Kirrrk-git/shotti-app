import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shotti_app/app/app.dart';
import 'package:shotti_app/core/logging/app_logger.dart';
import 'package:shotti_app/firebase_options.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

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

  // Initialize Firebase with fallback for offline/local-first resilience
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    AppLogger.i('Firebase initialized successfully', component: 'Bootstrap');
  } catch (e) {
    AppLogger.w(
      'Firebase initialization deferred or offline fallback: $e',
      component: 'Bootstrap',
      error: e,
    );
  }

  AppLogger.i('Shotti app initialized', component: 'Bootstrap');

  runApp(const ProviderScope(child: ShottiApp()));
}
