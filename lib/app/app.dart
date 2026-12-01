import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shotti_app/app/router/app_router.dart';
import 'package:shotti_app/app/theme/app_theme.dart';

/// Root application widget for Shotti.
class ShottiApp extends ConsumerWidget {
  const ShottiApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'Shotti',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: router,
    );
  }
}
