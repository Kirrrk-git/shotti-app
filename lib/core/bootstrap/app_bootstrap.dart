import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:shotti_app/core/logging/app_logger.dart';
import 'package:shotti_app/features/onboarding/presentation/onboarding_preferences.dart';
import 'package:shotti_app/firebase_options.dart';
import 'package:video_player/video_player.dart';

/// Coordinates staged startup warm-up so the splash video initializes first on
/// cold device launches without competing against Firebase or feed decoding.
abstract final class AppBootstrap {
  static const String splashVideoAsset = 'assets/media/shotti_splash_v2.mp4';

  static Future<void>? _firebaseFuture;
  static Future<bool>? _onboardingFuture;
  static VideoPlayerController? _preloadedSplashController;
  static Future<void>? _preloadedSplashInit;
  static bool _hasCompletedSessionSplash = false;

  /// True once the launch splash intro has completed (or was bypassed) during
  /// the current app process lifetime, preventing replays on resume/tab changes.
  static bool get hasCompletedSessionSplash => _hasCompletedSessionSplash;

  static void markSessionSplashCompleted() {
    _hasCompletedSessionSplash = true;
  }

  /// Disposes any pre-warmed splash video controller if the splash is skipped.
  static void discardPreloadedSplashVideo() {
    final existing = _preloadedSplashController;
    _preloadedSplashController = null;
    _preloadedSplashInit = null;
    if (existing != null) {
      unawaited(existing.dispose());
    }
  }

  @visibleForTesting
  static void resetSessionForTesting() {
    _hasCompletedSessionSplash = false;
    discardPreloadedSplashVideo();
  }

  static bool get _isWidgetTest {
    try {
      return WidgetsBinding.instance.runtimeType.toString().contains('Test');
    } catch (_) {
      return false;
    }
  }

  static bool get supportsSplashVideo =>
      !_isWidgetTest &&
      (kIsWeb || Platform.isAndroid || Platform.isIOS || Platform.isMacOS);

  /// Starts splash video decoder and lightweight preference lookup immediately.
  ///
  /// Heavy services (Firebase) are deferred via [startDeferredServices] until
  /// after the splash video begins playing so cold start remains uncontested.
  static void start() {
    if (supportsSplashVideo && _preloadedSplashController == null) {
      _warmupSplashVideo();
    }
    _onboardingFuture ??= const OnboardingPreferences().isOnboardingCompleted();
  }

  /// Initializes Firebase in the background once the splash video is playing.
  static void startDeferredServices() {
    _firebaseFuture ??= _initFirebase();
  }

  static Future<void> _initFirebase() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }
      AppLogger.i('Firebase initialized successfully', component: 'Bootstrap');
    } on FirebaseException catch (e) {
      if (e.code == 'duplicate-app') {
        AppLogger.i(
          'Firebase already initialized natively',
          component: 'Bootstrap',
        );
        return;
      }
      _firebaseFuture = null;
      AppLogger.w(
        'Firebase initialization deferred or offline fallback: ${e.code} ${e.message}',
        component: 'Bootstrap',
        error: e,
      );
    } catch (e) {
      _firebaseFuture = null;
      AppLogger.w(
        'Firebase initialization deferred or offline fallback: $e',
        component: 'Bootstrap',
        error: e,
      );
    }
  }

  static void _warmupSplashVideo() {
    try {
      final controller = VideoPlayerController.asset(
        splashVideoAsset,
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
      );
      _preloadedSplashController = controller;
      _preloadedSplashInit = controller.initialize().then((_) {
        // Set audio non-blockingly so surface/texture attachment isn't
        // delayed by an extra serialized platform round-trip before play().
        unawaited(controller.setVolume(0.7));
      });
    } catch (e) {
      AppLogger.w('Splash video pre-warm skipped: $e', component: 'Bootstrap');
      _preloadedSplashController?.dispose();
      _preloadedSplashController = null;
      _preloadedSplashInit = null;
    }
  }

  /// Transfers the pre-warmed splash video controller and its init future
  /// to [SplashScreen], or creates a fresh pair on subsequent visits.
  static ({VideoPlayerController controller, Future<void> initFuture})
  acquireSplashVideo() {
    final existing = _preloadedSplashController;
    final existingInit = _preloadedSplashInit;
    _preloadedSplashController = null;
    _preloadedSplashInit = null;

    if (existing != null && existingInit != null) {
      return (controller: existing, initFuture: existingInit);
    }

    final controller = VideoPlayerController.asset(
      splashVideoAsset,
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    final initFuture = controller.initialize().then((_) {
      unawaited(controller.setVolume(0.7));
    });
    return (controller: controller, initFuture: initFuture);
  }

  /// Waits briefly for Firebase initialization if needed.
  static Future<void> ensureFirebaseReady({
    Duration timeout = const Duration(milliseconds: 500),
  }) async {
    if (_isWidgetTest && Firebase.apps.isEmpty) {
      return;
    }
    startDeferredServices();
    final future = _firebaseFuture;
    if (future == null) return;
    try {
      await future.timeout(timeout);
    } catch (_) {
      // Non-fatal: offline and local-first flows continue safely.
    }
  }

  /// Returns the preloaded onboarding flag if available.
  static Future<bool>? peekOnboardingCompleted() => _onboardingFuture;
}
