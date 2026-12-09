import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/core/logging/app_logger.dart';
import 'package:shotti_app/core/widgets/app_error_view.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/features/camera/presentation/camera_screen.dart';
import 'package:shotti_app/features/challenges/presentation/challenges_screen.dart';
import 'package:shotti_app/features/explore/presentation/discover_swipe_screen.dart';
import 'package:shotti_app/features/explore/presentation/explore_screen.dart';
import 'package:shotti_app/features/friends_challenges/presentation/friends_challenges_screen.dart';
import 'package:shotti_app/features/home/presentation/home_screen.dart';
import 'package:shotti_app/features/onboarding/presentation/onboarding_screen.dart';
import 'package:shotti_app/features/profile_gallery/presentation/profile_gallery_screen.dart';
import 'package:shotti_app/features/review/domain/photo_filter.dart';
import 'package:shotti_app/features/review/presentation/review_screen.dart';
import 'package:shotti_app/features/shell/presentation/app_shell.dart';
import 'package:shotti_app/features/splash/presentation/splash_screen.dart';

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

/// Riverpod provider for GoRouter configuration.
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
        pageBuilder: (context, state, navigationShell) {
          final isBootSwap = !handledInitialBootRoute;
          handledInitialBootRoute = true;
          return _buildAppleSheetPage(
            state: state,
            instant: isBootSwap,
            child: AppShell(navigationShell: navigationShell),
          );
        },
        navigatorContainerBuilder: (context, navigationShell, children) {
          return AppShellPager(
            navigationShell: navigationShell,
            children: children,
          );
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                name: 'home',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/explore',
                name: 'explore',
                builder: (context, state) => const DiscoverSwipeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/challenges',
                name: 'challenges',
                builder: (context, state) => const ChallengesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                name: 'profile',
                builder: (context, state) => const ProfileGalleryScreen(),
              ),
            ],
          ),
        ],
      ),

      GoRoute(
        path: '/search',
        name: 'search',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) =>
            _buildAppleSheetPage(state: state, child: const ExploreScreen()),
      ),

      GoRoute(
        path: '/friends',
        name: 'friends',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _buildAppleSheetPage(
          state: state,
          child: const FriendsChallengesScreen(),
        ),
      ),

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
          if (extra is String) {
            imagePath = extra;
          } else if (extra is Map<String, Object?>) {
            imagePath = extra['path'] as String? ?? '';
            final maybeFilter = extra['filter'];
            if (maybeFilter is PhotoFilterPreset) {
              initialFilter = maybeFilter;
            }
          }
          return _buildAppleSheetPage(
            state: state,
            child: ReviewScreen(
              capturedImagePath: imagePath,
              initialFilter: initialFilter,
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
        actionHint: 'Tap below to return to the home screen.',
        retryLabel: 'Go Home',
        onRetry: () => context.go('/home'),
        isFullScreen: true,
      );
    },
  );
});
