import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/core/logging/app_logger.dart';
import 'package:shotti_app/core/widgets/app_error_view.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/features/camera/presentation/camera_screen.dart';
import 'package:shotti_app/features/inbox/presentation/added_to_shotti_sheet.dart';
import 'package:shotti_app/features/onboarding/presentation/onboarding_screen.dart';
import 'package:shotti_app/features/references/presentation/references_screen.dart';
import 'package:shotti_app/features/review/domain/photo_filter.dart';
import 'package:shotti_app/features/review/presentation/review_screen.dart';
import 'package:shotti_app/features/shell/presentation/app_shell.dart';
import 'package:shotti_app/features/splash/presentation/splash_screen.dart';
import 'package:shotti_app/features/studio/presentation/studio_screen.dart';
import 'package:shotti_app/features/together/presentation/together_screen.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'root',
);

CustomTransitionPage<void> _buildAppleSheetPage({
  required GoRouterState state,
  required Widget child,
  bool instant = false,
}) {
  if (instant) {
    return CustomTransitionPage<void>(
      key: state.pageKey,
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
      child: child,
      transitionsBuilder: (context, animation, secondaryAnimation, child) =>
          child,
    );
  }
  return CustomTransitionPage<void>(
    key: state.pageKey,
    transitionDuration: AppMotion.transition,
    reverseTransitionDuration: AppMotion.state,
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (AppMotion.reduceMotion(context)) {
        return FadeTransition(opacity: animation, child: child);
      }
      final curved = CurvedAnimation(
        parent: animation,
        curve: AppMotion.easeOutExpo,
        reverseCurve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.04),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Riverpod provider for GoRouter configuration implementing Option A
/// (`Studio · References · [Camera] · Together`).
final appRouterProvider = Provider<GoRouter>((ref) {
  // Suppress GoRouter's route animation during the very first transition out
  // of `/boot`, since [ShottiApp] owns the coordinated splash outro reveal.
  bool handledInitialBootRoute = false;

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/boot',
    debugLogDiagnostics: false,
    routes: [
      GoRoute(
        path: '/boot',
        name: 'boot',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => const NoTransitionPage<void>(
          child: ColoredBox(color: AppColors.splashVideoBg),
        ),
      ),

      StatefulShellRoute(
        navigatorContainerBuilder: (context, navigationShell, children) {
          return SwipeableBranchPager(
            navigationShell: navigationShell,
            children: children,
          );
        },
        pageBuilder: (context, state, navigationShell) {
          final isBootSwap = !handledInitialBootRoute;
          handledInitialBootRoute = true;
          return _buildAppleSheetPage(
            state: state,
            instant: isBootSwap,
            child: ShareIntakeHost(
              child: AppShell(navigationShell: navigationShell),
            ),
          );
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/studio',
                name: 'studio',
                builder: (context, state) => const StudioScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/references',
                name: 'references',
                builder: (context, state) => const ReferencesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            preload: true,
            routes: [
              GoRoute(
                path: '/together',
                name: 'together',
                builder: (context, state) => TogetherScreen(
                  initialTab: state.uri.queryParameters['tab'],
                ),
              ),
            ],
          ),
        ],
      ),

      // Legacy route redirects so bookmarks or deep links never 404.
      GoRoute(path: '/home', redirect: (context, state) => '/studio'),
      GoRoute(path: '/explore', redirect: (context, state) => '/references'),
      GoRoute(path: '/search', redirect: (context, state) => '/references'),
      GoRoute(path: '/challenges', redirect: (context, state) => '/together'),
      GoRoute(
        path: '/friends',
        redirect: (context, state) => '/together?tab=friends',
      ),
      GoRoute(path: '/profile', redirect: (context, state) => '/studio'),

      GoRoute(
        path: '/capture',
        name: 'capture',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) =>
            _buildAppleSheetPage(state: state, child: const CameraScreen()),
      ),

      GoRoute(
        path: '/review',
        name: 'review',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) {
          final extra = state.extra;
          String imagePath = '';
          var initialFilter = PhotoFilterPreset.original;
          var isUnsavedCapture = true;
          double? frameAspectRatio;
          if (extra is String) {
            imagePath = extra;
          } else if (extra is Map<String, Object?>) {
            imagePath = extra['path'] as String? ?? '';
            final maybeFilter = extra['filter'];
            if (maybeFilter is PhotoFilterPreset) {
              initialFilter = maybeFilter;
            }
            final maybeUnsaved = extra['isUnsavedCapture'];
            if (maybeUnsaved is bool) {
              isUnsavedCapture = maybeUnsaved;
            }
            final maybeAspect = extra['frameAspectRatio'];
            if (maybeAspect is num && maybeAspect > 0) {
              frameAspectRatio = maybeAspect.toDouble();
            }
          }
          return _buildAppleSheetPage(
            state: state,
            child: ReviewScreen(
              capturedImagePath: imagePath,
              initialFilter: initialFilter,
              isUnsavedCapture: isUnsavedCapture,
              capturedFrameAspectRatio: frameAspectRatio,
            ),
          );
        },
      ),

      GoRoute(
        path: '/onboarding',
        name: 'onboarding',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) {
          final isBootSwap = !handledInitialBootRoute;
          handledInitialBootRoute = true;
          return _buildAppleSheetPage(
            state: state,
            instant: isBootSwap,
            child: const OnboardingScreen(),
          );
        },
      ),

      GoRoute(
        path: '/splash',
        name: 'splash',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const SplashScreen(),
      ),
    ],
    errorBuilder: (context, state) {
      AppLogger.w('Route not found: ${state.uri}', component: 'Router');
      return AppErrorView(
        title: 'Page Not Found',
        message: 'The requested page could not be located.',
        actionHint: 'Tap below to return to your Vault.',
        retryLabel: 'Go to Vault',
        onRetry: () => context.go('/studio'),
        isFullScreen: true,
      );
    },
  );
});
