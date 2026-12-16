import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_typography.dart';
import 'package:shotti_app/core/input/keyboard_dismissal.dart';
import 'package:shotti_app/core/widgets/app_button.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/core/widgets/recreation_reference_stage.dart';
import 'package:shotti_app/core/widgets/shotti_soft_icons.dart';
import 'package:shotti_app/features/explore/data/demo_showcase_catalog.dart';
import 'package:shotti_app/features/explore/presentation/saved_lookbook_provider.dart';
import 'package:shotti_app/features/inbox/domain/inbox_reference.dart';

RectTween _linearHeroRectTween(Rect? begin, Rect? end) =>
    RectTween(begin: begin, end: end);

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
    this.sourceBorderRadius = 22.0,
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
    double sourceBorderRadius = 20.0,
  }) {
    return ReferencePreviewPage._(
      title: item.sample.title,
      categoryLabel: item.displayCategory,
      description: item.sample.tips,
      heroTag: heroTag,
      sourceBorderRadius: sourceBorderRadius,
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
    double sourceBorderRadius = 22.0,
  }) {
    return ReferencePreviewPage._(
      title: pair.title,
      categoryLabel: pair.sample.category,
      description: pair.sample.tips,
      heroTag: heroTag,
      sourceBorderRadius: sourceBorderRadius,
      assetPath: pair.referenceAsset,
      starterPair: pair,
      onRecreate: onRecreate,
    );
  }

  factory ReferencePreviewPage.inboxPhoto({
    required InboxReference item,
    required Future<void> Function() onRecreate,
    String? heroTag,
    double sourceBorderRadius = 20.0,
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
      sourceBorderRadius: sourceBorderRadius,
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
    double sourceBorderRadius = 26.0,
  }) {
    return ReferencePreviewPage._(
      title: title,
      categoryLabel: categoryLabel,
      description: description,
      heroTag: heroTag,
      sourceBorderRadius: sourceBorderRadius,
      assetPath: assetPath,
      onRecreate: onRecreate,
    );
  }

  static Future<void> show(BuildContext context, ReferencePreviewPage page) {
    final reduceMotion = AppMotion.reduceMotion(context);
    return Navigator.of(context, rootNavigator: true).push<void>(
      PageRouteBuilder<void>(
        opaque: false,
        barrierColor: Colors.transparent,
        transitionDuration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 380),
        reverseTransitionDuration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 280),
        pageBuilder: (_, _, _) => page,
        transitionsBuilder: (_, animation, _, child) {
          if (reduceMotion) {
            return FadeTransition(opacity: animation, child: child);
          }
          return child;
        },
      ),
    );
  }

  final String title;
  final String categoryLabel;
  final String description;
  final String? heroTag;
  final double sourceBorderRadius;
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

class _ReferencePreviewPageState extends ConsumerState<ReferencePreviewPage>
    with SingleTickerProviderStateMixin {
  // Default false so top-left inset displays the REF photo and REF badge.
  bool _showingReference = false;
  bool _launching = false;
  double _dragOffsetY = 0.0;
  double _snapStartY = 0.0;
  late final AnimationController _snapController;

  @override
  void initState() {
    super.initState();
    _snapController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 220),
        )..addListener(() {
          if (!mounted) return;
          final t = AppMotion.easeOutExpo.transform(_snapController.value);
          setState(() {
            _dragOffsetY = ui.lerpDouble(_snapStartY, 0.0, t) ?? 0.0;
          });
        });
  }

  @override
  void dispose() {
    _snapController.dispose();
    super.dispose();
  }

  void _onVerticalDragUpdate(DragUpdateDetails details) {
    if (_snapController.isAnimating) {
      _snapController.stop();
    }
    setState(() {
      _dragOffsetY = (_dragOffsetY + details.delta.dy).clamp(0.0, 320.0);
    });
  }

  void _onVerticalDragEnd(DragEndDetails details) {
    final velocityY = details.primaryVelocity ?? 0.0;
    if (_dragOffsetY > 90.0 || velocityY > 650.0) {
      HapticFeedback.selectionClick();
      Navigator.of(context).pop();
      return;
    }
    if (AppMotion.reduceMotion(context)) {
      setState(() => _dragOffsetY = 0.0);
      return;
    }
    _snapStartY = _dragOffsetY;
    _snapController.forward(from: 0.0);
  }

  Future<void> _handleRecreate() async {
    if (_launching) return;
    HapticFeedback.selectionClick();
    dismissKeyboard();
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
        showControls: false,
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
    final double dragProgress = (_dragOffsetY / 320.0).clamp(0.0, 1.0);
    final double sheetScale = reduceMotion ? 1.0 : (1.0 - dragProgress * 0.14);
    final double backdropAlpha = reduceMotion
        ? 1.0
        : (1.0 - dragProgress * 0.55).clamp(0.0, 1.0);

    Widget mediaLayer = _buildMedia();
    if (widget.heroTag != null) {
      mediaLayer = Hero(
        tag: widget.heroTag!,
        createRectTween: _linearHeroRectTween,
        flightShuttleBuilder:
            (
              flightContext,
              animation,
              flightDirection,
              fromHeroContext,
              toHeroContext,
            ) {
              final Widget media = _buildMedia();
              return AnimatedBuilder(
                animation: animation,
                builder: (context, child) {
                  final double t = Curves.easeOutCubic.transform(
                    animation.value,
                  );
                  final double radius =
                      ui.lerpDouble(widget.sourceBorderRadius, 0.0, t) ?? 0.0;
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(radius),
                    child: child,
                  );
                },
                child: media,
              );
            },
        child: mediaLayer,
      );
    }

    final Animation<double> routeAnim =
        ModalRoute.of(context)?.animation ?? kAlwaysCompleteAnimation;

    return AnimatedBuilder(
      animation: routeAnim,
      child: mediaLayer,
      builder: (context, mediaChild) {
        final double rawT = reduceMotion
            ? 1.0
            : routeAnim.value.clamp(0.0, 1.0);
        final double backdropFade = reduceMotion
            ? 1.0
            : const Interval(0.0, 0.50, curve: Curves.easeOut).transform(rawT);
        final double dragChromeFade = reduceMotion
            ? 1.0
            : (1.0 - dragProgress * 1.4).clamp(0.0, 1.0);
        final double chromeFade =
            (reduceMotion
                ? 1.0
                : const Interval(
                    0.24,
                    0.72,
                    curve: Curves.easeOutCubic,
                  ).transform(rawT)) *
            dragChromeFade;
        final double labelT = reduceMotion
            ? 1.0
            : const Interval(
                0.32,
                0.76,
                curve: AppMotion.easeOutExpo,
              ).transform(rawT);
        final double titleT = reduceMotion
            ? 1.0
            : const Interval(
                0.40,
                0.84,
                curve: AppMotion.easeOutExpo,
              ).transform(rawT);
        final double descT = reduceMotion
            ? 1.0
            : const Interval(
                0.48,
                0.90,
                curve: AppMotion.easeOutExpo,
              ).transform(rawT);
        final double ctaT = reduceMotion
            ? 1.0
            : const Interval(
                0.56,
                0.98,
                curve: AppMotion.easeOutExpo,
              ).transform(rawT);

        return Scaffold(
          key: const Key('references_recipe_sheet'),
          backgroundColor: const Color(0xFF09090B)
              .withValues(alpha: backdropAlpha * backdropFade),
          body: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onVerticalDragUpdate: _onVerticalDragUpdate,
            onVerticalDragEnd: _onVerticalDragEnd,
            onVerticalDragCancel: () {
              if (mounted && _dragOffsetY > 0) {
                _snapStartY = _dragOffsetY;
                _snapController.forward(from: 0.0);
              }
            },
            child: Transform.translate(
              offset: Offset(0, reduceMotion ? 0 : _dragOffsetY * 0.85),
              child: Transform.scale(
                scale: sheetScale,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(
                    reduceMotion ? 0 : dragProgress * 28.0,
                  ),
                  child: ColoredBox(
                    color: const Color(0xFF09090B)
                        .withValues(alpha: backdropFade),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // 1. Full-screen edge-to-edge photo
                        Positioned.fill(child: mediaChild!),

                        // 2. Top gradient scrim for clean floating controls
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          height: 136,
                          child: IgnorePointer(
                            child: Opacity(
                              opacity: chromeFade,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      const Color(0xFF09090B)
                                          .withValues(alpha: 0.56),
                                      Colors.transparent,
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),

                        // 3. Bottom atmospheric dark gradient scrim + choreographed metadata
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                stops: const [0.0, 0.28, 0.56, 1.0],
                                colors: [
                                  Colors.transparent,
                                  const Color(0xFF09090B)
                                      .withValues(alpha: 0.62 * chromeFade),
                                  const Color(0xFF09090B)
                                      .withValues(alpha: 0.88 * chromeFade),
                                  const Color(0xFF09090B)
                                      .withValues(alpha: 0.96 * chromeFade),
                                ],
                              ),
                            ),
                            child: SafeArea(
                              top: false,
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  24,
                                  84,
                                  24,
                                  24,
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Expanded(
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Opacity(
                                                opacity:
                                                    (labelT * dragChromeFade)
                                                        .clamp(0.0, 1.0),
                                                child: Transform.translate(
                                                  offset: Offset(
                                                    0,
                                                    (1 - labelT) * 10,
                                                  ),
                                                  child: Text(
                                                    widget.categoryLabel
                                                        .toUpperCase(),
                                                    style:
                                                        AppTypography.monoTelemetry(
                                                          color: const Color(
                                                            0xFFFFB6D4,
                                                          ),
                                                          fontSize: 11,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          letterSpacing: 1.3,
                                                        ),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(height: 8),
                                              Opacity(
                                                opacity:
                                                    (titleT * dragChromeFade)
                                                        .clamp(0.0, 1.0),
                                                child: Transform.translate(
                                                  offset: Offset(
                                                    0,
                                                    (1 - titleT) * 14,
                                                  ),
                                                  child: Text(
                                                    widget.title,
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .displaySmall
                                                        ?.copyWith(
                                                          color: Colors.white,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                          letterSpacing: -0.5,
                                                          height: 1.12,
                                                        ),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(height: 8),
                                              Opacity(
                                                opacity:
                                                    (descT * dragChromeFade)
                                                        .clamp(0.0, 1.0),
                                                child: Transform.translate(
                                                  offset: Offset(
                                                    0,
                                                    (1 - descT) * 16,
                                                  ),
                                                  child: Text(
                                                    widget.description,
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .bodyMedium
                                                        ?.copyWith(
                                                          color: Colors.white
                                                              .withValues(
                                                                alpha: 0.88,
                                                              ),
                                                          height: 1.48,
                                                        ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (widget.starterPair != null) ...[
                                          const SizedBox(width: 16),
                                          Opacity(
                                            opacity: (descT * dragChromeFade)
                                                .clamp(0.0, 1.0),
                                            child: Transform.translate(
                                              offset: Offset(
                                                0,
                                                (1 - descT) * 16,
                                              ),
                                              child: Padding(
                                                padding: const EdgeInsets.only(
                                                  bottom: 2,
                                                ),
                                                child: StackedPrintSwapThumb(
                                                  showingReference:
                                                      _showingReference,
                                                  referenceImage: Image.asset(
                                                    widget
                                                        .starterPair!
                                                        .referenceAsset,
                                                    fit: BoxFit.cover,
                                                    cacheWidth: 220,
                                                  ),
                                                  recreationImage: Image.asset(
                                                    widget
                                                        .starterPair!
                                                        .recreationAsset,
                                                    fit: BoxFit.cover,
                                                    cacheWidth: 220,
                                                  ),
                                                  onToggle: () {
                                                    HapticFeedback.selectionClick();
                                                    setState(
                                                      () => _showingReference =
                                                          !_showingReference,
                                                    );
                                                  },
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 24),
                                    Opacity(
                                      opacity: (ctaT * dragChromeFade).clamp(
                                        0.0,
                                        1.0,
                                      ),
                                      child: Transform.translate(
                                        offset: Offset(0, (1 - ctaT) * 18),
                                        child: AppButton(
                                          key: const Key(
                                            'recipe_shoot_in_camera_button',
                                          ),
                                          label: 'Recreate',
                                          variant: AppButtonVariant.brand,
                                          isLoading: _launching,
                                          isFullWidth: true,
                                          onPressed: _handleRecreate,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),

                        // 4. Floating top-bar controls & swipe handle
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          child: Opacity(
                            opacity: chromeFade,
                            child: SafeArea(
                              bottom: false,
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  12,
                                  16,
                                  0,
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 36,
                                      height: 4,
                                      margin: const EdgeInsets.only(bottom: 8),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(
                                          alpha: 0.45,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                    ),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        if (widget.starterPair == null)
                                          _FloatingActionIcon(
                                            icon: Icons.arrow_back_rounded,
                                            semanticLabel: 'Back',
                                            onPressed: () =>
                                                Navigator.of(context).pop(),
                                          )
                                        else
                                          const SizedBox.shrink(),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            if (widget.onToggleSaved != null)
                                              _FloatingActionIcon(
                                                key: const Key(
                                                  'recipe_save_queue_button',
                                                ),
                                                icon: Icons.bookmark_rounded,
                                                iconWidget: ShottiBookmarkIcon(
                                                  filled: isSaved,
                                                  size: 23,
                                                  color: isSaved
                                                      ? const Color(0xFFD97706)
                                                      : Colors.white,
                                                ),
                                                isActive: isSaved,
                                                semanticLabel: isSaved
                                                    ? 'Unsave look'
                                                    : 'Save for later',
                                                onPressed:
                                                    widget.onToggleSaved!,
                                              ),
                                            if (widget.starterPair != null) ...[
                                              const SizedBox(width: 8),
                                              _FloatingActionIcon(
                                                icon: Icons.close_rounded,
                                                semanticLabel: 'Close',
                                                onPressed: () =>
                                                    Navigator.of(context).pop(),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FloatingActionIcon extends StatelessWidget {
  const _FloatingActionIcon({
    super.key,
    required this.icon,
    this.iconWidget,
    required this.semanticLabel,
    required this.onPressed,
    this.isActive = false,
  });

  final IconData icon;
  final Widget? iconWidget;
  final String semanticLabel;
  final VoidCallback onPressed;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: SpringPressable(
        pressedScale: 0.92,
        onTap: onPressed,
        child: ClipOval(
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isActive ? Colors.white : const Color(0x99121116),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.22),
                  width: 0.7,
                ),
              ),
              alignment: Alignment.center,
              child: iconWidget ?? Icon(icon, color: Colors.white, size: 24),
            ),
          ),
        ),
      ),
    );
  }
}
