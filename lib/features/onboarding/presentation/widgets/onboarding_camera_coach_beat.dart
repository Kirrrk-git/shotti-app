import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/features/camera/domain/overlay_transform.dart';
import 'package:shotti_app/features/camera/presentation/widgets/camera_mode_bar.dart';
import 'package:shotti_app/features/camera/presentation/widgets/ghost_opacity_dock.dart';
import 'package:shotti_app/features/onboarding/presentation/widgets/recreation_showcase_data.dart';

bool get _isWidgetTest =>
    WidgetsBinding.instance.runtimeType.toString().contains('Test');

/// Beat 3: Full-screen interactive replica of Shotti's real CameraScreen.
///
/// Mirrors `CameraModeBar`, `GhostOpacityDock`, viewfinder controls, and shutter
/// while guiding the user step-by-step using floating curved dashed arrows.
class OnboardingCameraCoachBeat extends StatefulWidget {
  const OnboardingCameraCoachBeat({
    super.key,
    required this.initialMode,
    required this.initialOpacity,
    required this.onModeChanged,
    required this.onOpacityChanged,
    required this.onBack,
    required this.onSkip,
    required this.onCompleteCameraLesson,
  });

  final OverlayDisplayMode initialMode;
  final double initialOpacity;
  final ValueChanged<OverlayDisplayMode> onModeChanged;
  final ValueChanged<double> onOpacityChanged;
  final VoidCallback onBack;
  final VoidCallback onSkip;
  final VoidCallback onCompleteCameraLesson;

  @override
  State<OnboardingCameraCoachBeat> createState() =>
      _OnboardingCameraCoachBeatState();
}

class _OnboardingCameraCoachBeatState extends State<OnboardingCameraCoachBeat>
    with SingleTickerProviderStateMixin {
  static const double _slotStepPx = 62.0;

  final GlobalKey _stageKey = GlobalKey();
  final GlobalKey _modeBarKey = GlobalKey();
  final GlobalKey _opacityDockKey = GlobalKey();
  final GlobalKey _guideTargetKey = GlobalKey();
  final GlobalKey _shutterKey = GlobalKey();

  late CameraViewMode _viewMode;
  late double _opacity;
  bool _isGuideVisible = true;
  Offset _guideOffset = const Offset(-28, -24);
  int _coachStep = 0; // 0: ModeBar, 1: Opacity, 2: Drag Guide, 3: Shutter
  bool _guideAligned = false;
  bool _showShutterBlink = false;
  Timer? _measureSettleTimer;
  Timer? _alignAdvanceTimer;
  Timer? _blinkTimer;
  Timer? _completeTimer;

  late final AnimationController _pulseController;
  Rect? _targetRectInStage;

  @override
  void initState() {
    super.initState();
    _viewMode = CameraViewMode.ghost;
    _opacity = widget.initialOpacity;
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _scheduleTargetMeasure();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool reduce = AppMotion.reduceMotion(context);
    if (!reduce &&
        !_isWidgetTest &&
        _pulseController.status == AnimationStatus.dismissed) {
      _pulseController.forward().then((_) {
        if (mounted) _pulseController.reverse();
      });
    } else if (reduce) {
      _pulseController.stop();
    }
  }

  @override
  void dispose() {
    _measureSettleTimer?.cancel();
    _alignAdvanceTimer?.cancel();
    _blinkTimer?.cancel();
    _completeTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  void _scheduleTargetMeasure() {
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureActiveTarget());
    _measureSettleTimer?.cancel();
    if (!_isWidgetTest) {
      // Wait for OnboardingScreen AnimatedSwitcher slide-in to settle cleanly
      _measureSettleTimer = Timer(
        const Duration(milliseconds: 320),
        _measureActiveTarget,
      );
    }
  }

  void _measureActiveTarget() {
    if (!mounted) return;
    final GlobalKey targetKey = switch (_coachStep) {
      0 => _modeBarKey,
      1 => _opacityDockKey,
      2 => _guideTargetKey,
      _ => _shutterKey,
    };

    final RenderBox? stageBox =
        _stageKey.currentContext?.findRenderObject() as RenderBox?;
    final RenderBox? targetBox =
        targetKey.currentContext?.findRenderObject() as RenderBox?;
    if (stageBox == null || targetBox == null) return;

    final Offset topLeft = stageBox.globalToLocal(
      targetBox.localToGlobal(Offset.zero),
    );
    final Rect measured = topLeft & targetBox.size;
    if (_targetRectInStage != measured) {
      setState(() => _targetRectInStage = measured);
    }
  }

  void _advanceCoachStep([int? explicitStep]) {
    _alignAdvanceTimer?.cancel();
    final int next = explicitStep ?? (_coachStep + 1);
    if (next > 3) {
      _triggerShutterComplete();
      return;
    }

    setState(() {
      _coachStep = next;
      // Ensure guide and opacity slider stay visible when coaching fade or drag
      if (next >= 1 && _viewMode == CameraViewMode.normal) {
        _viewMode = CameraViewMode.outline;
        widget.onModeChanged(OverlayDisplayMode.outline);
      }
      if (next >= 1) {
        _isGuideVisible = true;
      }
    });
    if (!_isWidgetTest && !AppMotion.reduceMotion(context)) {
      _pulseController.forward(from: 0.0).then((_) {
        if (mounted) _pulseController.reverse();
      });
    }
    _scheduleTargetMeasure();
  }

  void _handleModeChanged(CameraViewMode mode) {
    setState(() {
      _viewMode = mode;
      if (mode == CameraViewMode.ghost) {
        widget.onModeChanged(OverlayDisplayMode.ghost);
      } else if (mode == CameraViewMode.outline) {
        widget.onModeChanged(OverlayDisplayMode.outline);
      }
    });
    if (_coachStep == 0 && mode == CameraViewMode.outline) {
      _advanceCoachStep(1);
    } else {
      _scheduleTargetMeasure();
    }
  }

  void _handleOpacityChanged(double val) {
    setState(() => _opacity = val.clamp(0.15, 0.90));
    widget.onOpacityChanged(_opacity);
  }

  void _handleOpacityChangeEnd(double val) {
    if (_coachStep == 1) {
      _advanceCoachStep(2);
    }
  }

  void _handleGuideDrag(Offset delta) {
    setState(() {
      _guideOffset = Offset(
        (_guideOffset.dx + delta.dx).clamp(-90.0, 90.0),
        (_guideOffset.dy + delta.dy).clamp(-105.0, 105.0),
      );
      _guideAligned = _guideOffset.distance < 22.0;
    });
    if (_guideAligned && _coachStep == 2) {
      _snapGuideAndAdvance();
    }
  }

  void _handleTapGuide() {
    HapticFeedback.selectionClick();
    _snapGuideAndAdvance();
  }

  void _snapGuideAndAdvance() {
    setState(() {
      _guideOffset = Offset.zero;
      _guideAligned = true;
    });
    if (_coachStep > 2) return;
    if (_isWidgetTest || AppMotion.reduceMotion(context)) {
      _advanceCoachStep(3);
      return;
    }
    _alignAdvanceTimer?.cancel();
    _alignAdvanceTimer = Timer(const Duration(milliseconds: 360), () {
      if (mounted && _coachStep <= 2) {
        _advanceCoachStep(3);
      }
    });
  }

  void _handleShutterTap() {
    if (_coachStep < 3) {
      HapticFeedback.lightImpact();
      _scheduleTargetMeasure();
      return;
    }
    _triggerShutterComplete();
  }

  void _triggerShutterComplete() {
    HapticFeedback.mediumImpact();
    setState(() => _showShutterBlink = true);
    _blinkTimer?.cancel();
    _completeTimer?.cancel();
    if (_isWidgetTest || AppMotion.reduceMotion(context)) {
      widget.onCompleteCameraLesson();
      return;
    }
    _blinkTimer = Timer(const Duration(milliseconds: 110), () {
      if (mounted) setState(() => _showShutterBlink = false);
    });
    _completeTimer = Timer(const Duration(milliseconds: 220), () {
      if (mounted) widget.onCompleteCameraLesson();
    });
  }

  String _coachTitle() {
    return switch (_coachStep) {
      0 =>
        _viewMode == CameraViewMode.normal
            ? 'Tap Outline on the right'
            : 'Tap Outline to trace edges',
      1 => 'Slide fade to see behind',
      2 =>
        _guideAligned ? 'Aligned! Ready to shoot' : 'Drag guide onto the cup',
      _ => 'Tap Shutter to capture',
    };
  }

  @override
  Widget build(BuildContext context) {
    final MatchedPhotoPair demoPair = OnboardingShowcaseData.pairs[1];
    final bool showGuide =
        _viewMode != CameraViewMode.normal && _isGuideVisible;
    final bool isOutline = _viewMode == CameraViewMode.outline;
    final bool reduce = AppMotion.reduceMotion(context);
    final OverlayTransform transform = OverlayTransform(
      opacity: _opacity,
      isVisible: _isGuideVisible,
      displayMode: isOutline
          ? OverlayDisplayMode.outline
          : OverlayDisplayMode.ghost,
    );

    return Theme(
      data: AppTheme.cameraDarkTheme,
      child: ColoredBox(
        color: AppColors.cameraBackground,
        child: SafeArea(
          child: Stack(
            key: _stageKey,
            fit: StackFit.expand,
            children: [
              // Base 3-part vertical structure mirroring CameraScreen
              Column(
                children: [
                  // Outer top bar: Smoked-glass floating top pill
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.cameraSurfaceOverlay,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.14),
                        ),
                      ),
                      child: Row(
                        children: [
                          _CameraCircleIcon(
                            icon: Icons.chevron_left_rounded,
                            iconSize: 26,
                            semanticLabel: 'Back',
                            touchTargetSize: AppTheme.minTouchTarget,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              widget.onBack();
                            },
                          ),
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  'Shotti',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.4,
                                  ),
                                ),
                                Text(
                                  'Step 02 · Interactive preview',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.80),
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Semantics(
                            button: true,
                            excludeSemantics: true,
                            label: 'Skip onboarding',
                            onTap: () {
                              HapticFeedback.selectionClick();
                              widget.onSkip();
                            },
                            child: InkWell(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                widget.onSkip();
                              },
                              borderRadius: BorderRadius.circular(999),
                              child: Container(
                                constraints: const BoxConstraints(
                                  minWidth: AppTheme.minTouchTarget,
                                  minHeight: AppTheme.minTouchTarget,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                alignment: Alignment.center,
                                child: const Text(
                                  'Skip',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Center Full-Bleed Rounded Viewfinder Frame
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(26),
                        child: Container(
                          color: Colors.black,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              // Underlying simulated live camera scene (user's table)
                              Image.asset(
                                demoPair.recreatedAsset,
                                fit: BoxFit.cover,
                                gaplessPlayback: true,
                                errorBuilder: (_, _, _) =>
                                    Container(color: Colors.black),
                              ),
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: RadialGradient(
                                    radius: 1.05,
                                    colors: [
                                      Colors.transparent,
                                      Colors.black.withValues(alpha: 0.25),
                                    ],
                                  ),
                                ),
                              ),

                              // Subtle rounded white L-corner framing brackets
                              Positioned.fill(
                                child: IgnorePointer(
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: CustomPaint(
                                      painter: _ViewfinderBracketsPainter(
                                        color: Colors.white.withValues(
                                          alpha: 0.45,
                                        ),
                                        cornerRadius: 12.0,
                                      ),
                                    ),
                                  ),
                                ),
                              ),

                              // Alignment target silhouette box visible during drag step
                              if (showGuide && _coachStep >= 2)
                                IgnorePointer(
                                  child: Padding(
                                    padding: const EdgeInsets.only(bottom: 72),
                                    child: Center(
                                      child: Container(
                                        width: 204,
                                        height: 240,
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                          border: Border.all(
                                            color: _guideAligned
                                                ? AppColors.studioMint
                                                : Colors.white.withValues(
                                                    alpha: 0.35,
                                                  ),
                                            width: _guideAligned ? 2.4 : 1.4,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),

                              // Framed Draggable Reference Guide Overlay
                              if (showGuide)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 72),
                                  child: Center(
                                    child: Transform.translate(
                                      offset: _guideOffset,
                                      child: Semantics(
                                        button: true,
                                        label: 'Draggable overlay guide. Tap or drag onto the cup.',
                                        onTap: _handleTapGuide,
                                        child: GestureDetector(
                                          key: const Key(
                                            'coach_draggable_guide',
                                          ),
                                          onPanUpdate: (d) =>
                                              _handleGuideDrag(d.delta),
                                          onTap: _handleTapGuide,
                                          child: Container(
                                            key: _guideTargetKey,
                                            width: 204,
                                            height: 240,
                                            decoration: BoxDecoration(
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                              border: Border.all(
                                                color: _guideAligned
                                                    ? AppColors.studioMint
                                                    : isOutline
                                                    ? AppColors.studioMint
                                                          .withValues(
                                                            alpha: 0.88,
                                                          )
                                                    : AppColors.primaryVibrant
                                                          .withValues(
                                                            alpha: 0.85,
                                                          ),
                                                width: 2.2,
                                              ),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: Colors.black
                                                      .withValues(alpha: 0.28),
                                                  blurRadius: 14,
                                                  offset: const Offset(0, 6),
                                                ),
                                              ],
                                            ),
                                            clipBehavior: Clip.antiAlias,
                                            child: Stack(
                                              fit: StackFit.expand,
                                              children: [
                                                Opacity(
                                                  opacity: _opacity.clamp(
                                                    0.18,
                                                    0.90,
                                                  ),
                                                  child: isOutline
                                                      ? ColorFiltered(
                                                          colorFilter:
                                                              const ColorFilter.matrix(
                                                                <double>[
                                                                  0.2,
                                                                  0.2,
                                                                  0.2,
                                                                  0,
                                                                  10,
                                                                  0.4,
                                                                  0.9,
                                                                  0.7,
                                                                  0,
                                                                  48,
                                                                  0.3,
                                                                  0.7,
                                                                  0.8,
                                                                  0,
                                                                  45,
                                                                  0,
                                                                  0,
                                                                  0,
                                                                  1,
                                                                  0,
                                                                ],
                                                              ),
                                                          child: Image.asset(
                                                            demoPair
                                                                .referenceAsset,
                                                            fit: BoxFit.cover,
                                                            gaplessPlayback:
                                                                true,
                                                            errorBuilder: (
                                                              _,
                                                              _,
                                                              _,
                                                            ) => const SizedBox(),
                                                          ),
                                                        )
                                                      : Image.asset(
                                                          demoPair
                                                              .referenceAsset,
                                                          fit: BoxFit.cover,
                                                          gaplessPlayback: true,
                                                          errorBuilder: (
                                                            _,
                                                            _,
                                                            _,
                                                          ) => const SizedBox(),
                                                        ),
                                                ),
                                                Positioned(
                                                  bottom: 8,
                                                  left: 8,
                                                  right: 8,
                                                  child: Center(
                                                    child: Container(
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                            horizontal: 10,
                                                            vertical: 4,
                                                          ),
                                                      decoration: BoxDecoration(
                                                        color: AppColors
                                                            .cameraSurfaceOverlay,
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              999,
                                                            ),
                                                      ),
                                                      child: Row(
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        children: [
                                                          Icon(
                                                            _guideAligned
                                                                ? Icons
                                                                      .check_circle_rounded
                                                                : Icons
                                                                      .open_with_rounded,
                                                            size: 13,
                                                            color: _guideAligned
                                                                ? AppColors
                                                                      .studioMint
                                                                : Colors.white,
                                                          ),
                                                          const SizedBox(
                                                            width: 4,
                                                          ),
                                                          Flexible(
                                                            child: Text(
                                                              _guideAligned
                                                                  ? 'Aligned'
                                                                  : 'Drag guide',
                                                              maxLines: 1,
                                                              overflow:
                                                                  TextOverflow
                                                                      .ellipsis,
                                                              style: const TextStyle(
                                                                color: Colors
                                                                    .white,
                                                                fontSize: 10.5,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w700,
                                                              ),
                                                            ),
                                                          ),
                                                        ],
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
                                )
                              else
                                Center(
                                  child: SizedBox(
                                    key: _guideTargetKey,
                                    width: 140,
                                    height: 140,
                                  ),
                                ),

                              // Top-right 3 circular camera tools matching CameraScreen
                              Positioned(
                                top: 14,
                                right: 14,
                                child: ExcludeSemantics(
                                  child: IgnorePointer(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        _CameraCircleIcon(
                                          icon: Icons.flash_off_rounded,
                                          iconSize: 19,
                                          onTap: () {},
                                        ),
                                        const SizedBox(height: 10),
                                        Container(
                                          width: 40,
                                          height: 40,
                                          decoration: BoxDecoration(
                                            color: Colors.black.withValues(
                                              alpha: 0.45,
                                            ),
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: Colors.white24,
                                              width: 0.8,
                                            ),
                                          ),
                                          alignment: Alignment.center,
                                          child: const Text(
                                            '1x',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        _CameraCircleIcon(
                                          icon: Icons.sync_rounded,
                                          iconSize: 21,
                                          onTap: () {},
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),

                              // Real GhostOpacityDock (`bottom: 50`)
                              if (_viewMode != CameraViewMode.normal)
                                Positioned(
                                  left: 0,
                                  right: 0,
                                  bottom: 50,
                                  child: KeyedSubtree(
                                    key: _opacityDockKey,
                                    child: GhostOpacityDock(
                                      transform: transform,
                                      onOpacityChanged: _handleOpacityChanged,
                                      onOpacityChangeEnd:
                                          _handleOpacityChangeEnd,
                                      onToggleVisibility: () {
                                        HapticFeedback.selectionClick();
                                        setState(
                                          () => _isGuideVisible =
                                              !_isGuideVisible,
                                        );
                                        if (_coachStep == 1) {
                                          _advanceCoachStep(2);
                                        }
                                      },
                                    ),
                                  ),
                                ),

                              // Real CameraModeBar (`bottom: 8`)
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: 8,
                                child: Center(
                                  child: KeyedSubtree(
                                    key: _modeBarKey,
                                    child: CameraModeBar(
                                      activeMode: _viewMode,
                                      onModeChanged: _handleModeChanged,
                                    ),
                                  ),
                                ),
                              ),

                              // Shutter capture flash blink
                              IgnorePointer(
                                child: AnimatedOpacity(
                                  opacity: _showShutterBlink ? 0.72 : 0.0,
                                  duration: const Duration(milliseconds: 90),
                                  child: Container(color: Colors.white),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Sculpted Dark Frosted Shutter & Reference-Thumb Dock
                  Container(
                    margin: const EdgeInsets.only(top: 6),
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                    decoration: BoxDecoration(
                      color: AppColors.cameraSurface.withValues(alpha: 0.92),
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(24),
                      ),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.12),
                        width: 1.0,
                      ),
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 78),
                      child: Row(
                        children: [
                          // Left Reference Thumb Circle
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white54,
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.35),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Image.asset(
                              demoPair.referenceAsset,
                              fit: BoxFit.cover,
                              gaplessPlayback: true,
                              errorBuilder: (_, _, _) => const SizedBox(),
                            ),
                          ),
                          const Spacer(),
                          // Satin-Ringed Tactile Center Shutter Ring
                          Semantics(
                            button: true,
                            label: 'Capture shutter preview',
                            child: GestureDetector(
                              key: _shutterKey,
                              onTap: _handleShutterTap,
                              child: Container(
                                width: 72,
                                height: 72,
                                padding: const EdgeInsets.all(4.5),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: SweepGradient(
                                    colors: _coachStep == 3
                                        ? [
                                            AppColors.studioMint,
                                            AppColors.studioMint.withValues(
                                              alpha: 0.72,
                                            ),
                                            AppColors.studioMint,
                                          ]
                                        : [
                                            AppColors.primaryVibrant,
                                            AppColors.claySpecular.withValues(
                                              alpha: 0.85,
                                            ),
                                            AppColors.primaryVibrant,
                                          ],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          (_coachStep == 3
                                                  ? AppColors.studioMint
                                                  : AppColors.primaryVibrant)
                                              .withValues(alpha: 0.32),
                                      blurRadius: 14,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Container(
                                  padding: const EdgeInsets.all(2.5),
                                  decoration: const BoxDecoration(
                                    color: AppColors.cameraSurface,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: _coachStep == 3
                                            ? [
                                                Colors.white,
                                                AppColors.claySpecular,
                                              ]
                                            : [
                                                Colors.white.withValues(
                                                  alpha: 0.90,
                                                ),
                                                Colors.white.withValues(
                                                  alpha: 0.68,
                                                ),
                                              ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const Spacer(),
                          // Next / Done pill shortcut on right side of dock
                          Semantics(
                            button: true,
                            excludeSemantics: true,
                            label: _coachStep >= 3
                                ? 'Complete camera lesson'
                                : 'Next camera tip',
                            onTap: () {
                              HapticFeedback.selectionClick();
                              _advanceCoachStep();
                            },
                            child: InkWell(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                _advanceCoachStep();
                              },
                              borderRadius: BorderRadius.circular(999),
                              child: Container(
                                constraints: const BoxConstraints(
                                  minWidth: 64,
                                  minHeight: AppTheme.minTouchTarget,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: _coachStep >= 3
                                      ? AppColors.primary
                                      : Colors.white.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: _coachStep >= 3
                                        ? AppColors.claySpecular.withValues(
                                            alpha: 0.45,
                                          )
                                        : Colors.white24,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  _coachStep >= 3 ? 'Done' : 'Next',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              // Floating Directional Callout Pill + Curved Dashed Arrow Overlay
              LayoutBuilder(
                builder: (context, constraints) {
                  return _FloatingDashedCoachLayer(
                    stageSize: constraints.biggest,
                    coachStep: _coachStep,
                    viewModeSlot: _viewMode.slot,
                    slotStepPx: _slotStepPx,
                    label: _coachTitle(),
                    targetRect: _targetRectInStage,
                    pulseAnimation: _pulseController,
                    reduceMotion: reduce,
                    onTapCallout: () {
                      HapticFeedback.selectionClick();
                      _advanceCoachStep();
                    },
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FloatingDashedCoachLayer extends StatelessWidget {
  const _FloatingDashedCoachLayer({
    required this.stageSize,
    required this.coachStep,
    required this.viewModeSlot,
    required this.slotStepPx,
    required this.label,
    required this.targetRect,
    required this.pulseAnimation,
    required this.reduceMotion,
    required this.onTapCallout,
  });

  final Size stageSize;
  final int coachStep;
  final int viewModeSlot;
  final double slotStepPx;
  final String label;
  final Rect? targetRect;
  final Animation<double> pulseAnimation;
  final bool reduceMotion;
  final VoidCallback onTapCallout;

  @override
  Widget build(BuildContext context) {
    final double outlineDxFromBarCenter = (2 - viewModeSlot) * slotStepPx;
    final Rect fallbackTarget = switch (coachStep) {
      0 => Rect.fromCenter(
        center: Offset(stageSize.width * 0.50, stageSize.height - 134),
        width: 344,
        height: 38,
      ),
      1 => Rect.fromCenter(
        center: Offset(stageSize.width * 0.50, stageSize.height - 182),
        width: 320,
        height: 62,
      ),
      2 => Rect.fromCenter(
        center: Offset(stageSize.width * 0.50, stageSize.height * 0.40),
        width: 204,
        height: 240,
      ),
      _ => Rect.fromCenter(
        center: Offset(stageSize.width * 0.50, stageSize.height - 54),
        width: 72,
        height: 72,
      ),
    };

    final Rect rect = targetRect ?? fallbackTarget;
    final Offset targetPoint = switch (coachStep) {
      0 => Offset(
        (rect.center.dx + outlineDxFromBarCenter).clamp(
          42.0,
          stageSize.width - 28.0,
        ),
        rect.top + 6,
      ),
      1 => Offset(rect.center.dx, rect.top + 12),
      2 => Offset(rect.center.dx, rect.top + 6),
      _ => Offset(rect.center.dx, rect.top + 4),
    };

    final Offset pillCenter = switch (coachStep) {
      0 => Offset(
        (stageSize.width * 0.36).clamp(112.0, stageSize.width - 112.0),
        (targetPoint.dy - 126).clamp(108.0, stageSize.height - 230.0),
      ),
      1 => Offset(
        (stageSize.width * 0.60).clamp(112.0, stageSize.width - 112.0),
        (targetPoint.dy - 108).clamp(108.0, stageSize.height - 220.0),
      ),
      2 => Offset(
        (stageSize.width * 0.50).clamp(112.0, stageSize.width - 112.0),
        (targetPoint.dy - 64).clamp(74.0, stageSize.height * 0.30),
      ),
      _ => Offset(
        (stageSize.width * 0.36).clamp(112.0, stageSize.width - 112.0),
        (targetPoint.dy - 138).clamp(108.0, stageSize.height - 180.0),
      ),
    };

    return AnimatedBuilder(
      animation: pulseAnimation,
      builder: (context, _) {
        final double floatDy = reduceMotion ? 0.0 : pulseAnimation.value * -4.0;
        final Offset animatedPill = pillCenter + Offset(0, floatDy);
        final Color accent = coachStep == 3
            ? AppColors.studioMint
            : AppColors.sunbeam;

        return Stack(
          fit: StackFit.expand,
          children: [
            IgnorePointer(
              child: CustomPaint(
                painter: _DashedTrailArrowPainter(
                  start: animatedPill + const Offset(0, 22),
                  end: targetPoint,
                  accent: accent,
                ),
              ),
            ),
            Positioned(
              left: (animatedPill.dx - 118).clamp(
                14.0,
                (stageSize.width - 248).clamp(14.0, 1000.0),
              ),
              top: animatedPill.dy - 22,
              child: GestureDetector(
                onTap: onTapCallout,
                child: Container(
                  constraints: const BoxConstraints(
                    maxWidth: 236,
                    minHeight: 42,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.cameraSurface.withValues(alpha: 0.94),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: accent.withValues(alpha: 0.90),
                      width: 1.6,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.45),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _DashedTrailArrowPainter extends CustomPainter {
  const _DashedTrailArrowPainter({
    required this.start,
    required this.end,
    required this.accent,
  });

  final Offset start;
  final Offset end;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset mid = Offset(
      (start.dx + end.dx) * 0.5 + (end.dx > start.dx ? -28.0 : 28.0),
      (start.dy + end.dy) * 0.5,
    );
    final Path curve = Path()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo(mid.dx, mid.dy, end.dx, end.dy);

    final Paint shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round;

    final Paint dashPaint = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    const double dashLen = 7.0;
    const double gapLen = 6.0;

    for (final metric in curve.computeMetrics()) {
      final double total = math.max(0.0, metric.length - 10.0);
      double dist = 0.0;
      while (dist < total) {
        final double nextEnd = math.min(dist + dashLen, total);
        final Path segment = metric.extractPath(dist, nextEnd);
        canvas.drawPath(segment, shadowPaint);
        canvas.drawPath(segment, dashPaint);
        dist += dashLen + gapLen;
      }

      final tangent = metric.getTangentForOffset(metric.length);
      if (tangent != null) {
        final double angle = math.atan2(-tangent.vector.dy, tangent.vector.dx);
        canvas.save();
        canvas.translate(end.dx, end.dy);
        canvas.rotate(angle);
        final Path head = Path()
          ..moveTo(2, 0)
          ..lineTo(-10, -6.5)
          ..lineTo(-7.5, 0)
          ..lineTo(-10, 6.5)
          ..close();
        canvas.drawPath(head, Paint()..color = accent);
        canvas.restore();
      }
    }

    canvas.drawCircle(
      end,
      7.0,
      Paint()..color = accent.withValues(alpha: 0.24),
    );
  }

  @override
  bool shouldRepaint(covariant _DashedTrailArrowPainter oldDelegate) =>
      oldDelegate.start != start ||
      oldDelegate.end != end ||
      oldDelegate.accent != accent;
}

class _ViewfinderBracketsPainter extends CustomPainter {
  const _ViewfinderBracketsPainter({
    required this.color,
    this.cornerRadius = 12.0,
  });

  static const double _armLength = 22.0;

  final Color color;
  final double cornerRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final double r = math.min(
      cornerRadius,
      math.min(size.width, size.height) * 0.25,
    );
    final double arm = math.max(_armLength, r + 4.0);
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    final Path path = Path()
      // Top-left
      ..moveTo(0, arm)
      ..lineTo(0, r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..lineTo(arm, 0)
      // Top-right
      ..moveTo(size.width - arm, 0)
      ..lineTo(size.width - r, 0)
      ..quadraticBezierTo(size.width, 0, size.width, r)
      ..lineTo(size.width, arm)
      // Bottom-left
      ..moveTo(0, size.height - arm)
      ..lineTo(0, size.height - r)
      ..quadraticBezierTo(0, size.height, r, size.height)
      ..lineTo(arm, size.height)
      // Bottom-right
      ..moveTo(size.width - arm, size.height)
      ..lineTo(size.width - r, size.height)
      ..quadraticBezierTo(size.width, size.height, size.width, size.height - r)
      ..lineTo(size.width, size.height - arm);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _ViewfinderBracketsPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.cornerRadius != cornerRadius;
}

class _CameraCircleIcon extends StatelessWidget {
  const _CameraCircleIcon({
    required this.icon,
    required this.iconSize,
    required this.onTap,
    this.semanticLabel,
    this.touchTargetSize = 40.0,
  });

  final IconData icon;
  final double iconSize;
  final VoidCallback onTap;
  final String? semanticLabel;
  final double touchTargetSize;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: semanticLabel != null,
      label: semanticLabel,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: SizedBox(
          width: touchTargetSize,
          height: touchTargetSize,
          child: Center(
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.45),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white24, width: 0.8),
              ),
              child: Icon(icon, size: iconSize, color: Colors.white),
            ),
          ),
        ),
      ),
    );
  }
}
