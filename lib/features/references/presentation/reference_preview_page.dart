import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/core/widgets/app_button.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/core/widgets/recreation_reference_stage.dart';
import 'package:shotti_app/features/explore/data/demo_showcase_catalog.dart';
import 'package:shotti_app/features/explore/presentation/saved_lookbook_provider.dart';
import 'package:shotti_app/features/inbox/domain/inbox_reference.dart';

/// Full-screen edge-to-edge reference preview with shared-element Hero
/// transition, frosted dark atmospheric gradient overlay for contrast, and a
/// single dominant `Recreate` CTA.
class ReferencePreviewPage extends ConsumerStatefulWidget {
  const ReferencePreviewPage._({
    required this.title,
    required this.categoryLabel,
    required this.description,
    required this.onRecreate,
    this.heroTag,
    this.assetPath,
    this.filePath,
    this.starterPair,
    this.sampleId,
    this.onToggleSaved,
  });

  factory ReferencePreviewPage.sample({
    required DemoShowcaseItem item,
    required VoidCallback onRecreate,
    required VoidCallback onToggleSaved,
    String? heroTag,
  }) {
    return ReferencePreviewPage._(
      title: item.sample.title,
      categoryLabel: item.displayCategory,
      description: item.sample.tips,
      heroTag: heroTag,
      assetPath: item.sample.assetPath,
      sampleId: item.sample.id,
      onRecreate: onRecreate,
      onToggleSaved: onToggleSaved,
    );
  }

  factory ReferencePreviewPage.starterPair({
    required DemoProfilePair pair,
    required VoidCallback onRecreate,
    String? heroTag,
  }) {
    return ReferencePreviewPage._(
      title: pair.title,
      categoryLabel: pair.sample.category,
      description: pair.sample.tips,
      heroTag: heroTag,
      assetPath: pair.referenceAsset,
      starterPair: pair,
      onRecreate: onRecreate,
    );
  }

  factory ReferencePreviewPage.inboxPhoto({
    required InboxReference item,
    required Future<void> Function() onRecreate,
    String? heroTag,
  }) {
    final desc = item.sourceUrl != null
        ? 'From ${item.platform.label}. Frame this look live over your camera.'
        : 'Saved on your device. Frame this photo live over your camera.';
    return ReferencePreviewPage._(
      title: item.displayTitle,
      categoryLabel: item.kind == InboxItemKind.url
          ? item.platform.label
          : 'Saved Photo',
      description: desc,
      heroTag: heroTag,
      filePath: item.imagePath,
      onRecreate: onRecreate,
    );
  }

  factory ReferencePreviewPage.challenge({
    required String title,
    required String categoryLabel,
    required String description,
    required String assetPath,
    required VoidCallback onRecreate,
    String? heroTag,
  }) {
    return ReferencePreviewPage._(
      title: title,
      categoryLabel: categoryLabel,
      description: description,
      heroTag: heroTag,
      assetPath: assetPath,
      onRecreate: onRecreate,
    );
  }

  static Future<void> show(BuildContext context, ReferencePreviewPage page) {
    final reduceMotion = AppMotion.reduceMotion(context);
    return Navigator.of(context, rootNavigator: true).push<void>(
      PageRouteBuilder<void>(
        transitionDuration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 340),
        reverseTransitionDuration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 260),
        pageBuilder: (_, _, _) => page,
        transitionsBuilder: (_, animation, _, child) {
          if (reduceMotion) return child;
          final curved = CurvedAnimation(
            parent: animation,
            curve: AppMotion.easeOutExpo,
            reverseCurve: Curves.easeInCubic,
          );
          return FadeTransition(opacity: curved, child: child);
        },
      ),
    );
  }

  final String title;
  final String categoryLabel;
  final String description;
  final String? heroTag;
  final String? assetPath;
  final String? filePath;
  final DemoProfilePair? starterPair;
  final String? sampleId;
  final FutureOrVoidCallback onRecreate;
  final VoidCallback? onToggleSaved;

  @override
  ConsumerState<ReferencePreviewPage> createState() =>
      _ReferencePreviewPageState();
}

typedef FutureOrVoidCallback = dynamic Function();

class _ReferencePreviewPageState extends ConsumerState<ReferencePreviewPage> {
  // Default false so top-left inset displays the REF photo and REF badge.
  bool _showingReference = false;
  bool _launching = false;

  Future<void> _handleRecreate() async {
    if (_launching) return;
    HapticFeedback.selectionClick();
    setState(() => _launching = true);
    try {
      Navigator.of(context).pop();
      await Future<void>.sync(widget.onRecreate);
    } finally {
      if (mounted) setState(() => _launching = false);
    }
  }

  Widget _buildMedia() {
    final pair = widget.starterPair;
    if (pair != null) {
      return RecreationReferenceStage(
        recreationWidget: Image.asset(
          pair.recreationAsset,
          fit: BoxFit.cover,
          cacheWidth: 1080,
        ),
        referenceWidget: Image.asset(
          pair.referenceAsset,
          fit: BoxFit.cover,
          cacheWidth: 1080,
        ),
        showingReference: _showingReference,
        onToggleReference: () {
          HapticFeedback.selectionClick();
          setState(() => _showingReference = !_showingReference);
        },
        onTryInCamera: null,
      );
    }

    if (widget.filePath != null && widget.filePath!.isNotEmpty) {
      return Image.file(
        File(widget.filePath!),
        fit: BoxFit.cover,
        cacheWidth: 1080,
        errorBuilder: (_, _, _) => const ColoredBox(
          color: AppColors.obsidian,
          child: Center(
            child: Icon(
              Icons.broken_image_outlined,
              size: 40,
              color: Colors.white54,
            ),
          ),
        ),
      );
    }

    return Image.asset(
      widget.assetPath ?? 'assets/demo_gallery/demo_cafe_editorial.jpg',
      fit: BoxFit.cover,
      cacheWidth: 1080,
    );
  }

  @override
  Widget build(BuildContext context) {
    final sampleId = widget.sampleId;
    final isSaved =
        sampleId != null && ref.watch(savedLookbookProvider).contains(sampleId);
    final reduceMotion = AppMotion.reduceMotion(context);

    Widget mediaLayer = _buildMedia();
    if (widget.heroTag != null) {
      mediaLayer = Hero(tag: widget.heroTag!, child: mediaLayer);
    }

    return Scaffold(
      key: const Key('references_recipe_sheet'),
      backgroundColor: AppColors.obsidian,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Full-screen edge-to-edge photo
          Positioned.fill(child: mediaLayer),

          // 2. Top gradient scrim for clean floating controls
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 136,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      AppColors.obsidian.withValues(alpha: 0.56),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),

          // 3. Bottom atmospheric dark gradient scrim for seamless contrast
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.24, 0.58, 1.0],
                  colors: [
                    Colors.transparent,
                    AppColors.obsidian.withValues(alpha: 0.42),
                    AppColors.obsidian.withValues(alpha: 0.82),
                    AppColors.obsidian.withValues(alpha: 0.94),
                  ],
                ),
              ),
              child: SafeArea(
                top: false,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: reduceMotion ? 1.0 : 0.0, end: 1.0),
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 300),
                  curve: AppMotion.easeOutExpo,
                  builder: (context, t, child) {
                    return Opacity(
                      opacity: t,
                      child: Transform.translate(
                        offset: Offset(0, (1 - t) * 16),
                        child: child,
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 56, 24, 24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          widget.categoryLabel.toUpperCase(),
                          style: const TextStyle(
                            color: Color(0xFFFFB6D4),
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          widget.title,
                          style: Theme.of(context).textTheme.displaySmall
                              ?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                                height: 1.15,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          widget.description,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: Colors.white.withValues(alpha: 0.88),
                                height: 1.5,
                              ),
                        ),
                        const SizedBox(height: 24),
                        AppButton(
                          key: const Key('recipe_shoot_in_camera_button'),
                          label: 'Recreate',
                          variant: AppButtonVariant.brand,
                          isLoading: _launching,
                          isFullWidth: true,
                          onPressed: _handleRecreate,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // 4. Floating top-bar controls
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.starterPair == null)
                      _FloatingActionIcon(
                        icon: Icons.arrow_back_rounded,
                        semanticLabel: 'Back',
                        onPressed: () => Navigator.of(context).pop(),
                      )
                    else
                      const SizedBox.shrink(),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.onToggleSaved != null)
                          _FloatingActionIcon(
                            key: const Key('recipe_save_queue_button'),
                            icon: isSaved
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_border_rounded,
                            isActive: isSaved,
                            semanticLabel: isSaved
                                ? 'Unsave look'
                                : 'Save for later',
                            onPressed: widget.onToggleSaved!,
                          ),
                        if (widget.starterPair != null) ...[
                          const SizedBox(width: 8),
                          _FloatingActionIcon(
                            icon: Icons.close_rounded,
                            semanticLabel: 'Close',
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FloatingActionIcon extends StatelessWidget {
  const _FloatingActionIcon({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.isActive = false,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback onPressed;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Material(
        color: isActive
            ? AppColors.primary.withValues(alpha: 0.92)
            : AppColors.obsidian.withValues(alpha: 0.42),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon, color: Colors.white, size: 24),
          ),
        ),
      ),
    );
  }
}
