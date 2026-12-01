import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/app/theme/app_typography.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/features/camera/domain/camera_state.dart';
import 'package:shotti_app/features/camera/domain/overlay_transform.dart';
import 'package:shotti_app/features/camera/domain/reference_image.dart';
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';
import 'package:shotti_app/features/camera/presentation/widgets/bottom_mode_carousel.dart';
import 'package:shotti_app/features/camera/presentation/widgets/camera_mode_bar.dart';
import 'package:shotti_app/features/camera/presentation/widgets/camera_viewfinder.dart';
import 'package:shotti_app/features/camera/presentation/widgets/focus_exposure_reticle.dart';
import 'package:shotti_app/features/camera/presentation/widgets/ghost_opacity_dock.dart';
import 'package:shotti_app/features/camera/presentation/widgets/ghost_overlay_layer.dart';
import 'package:shotti_app/features/camera/presentation/widgets/horizon_level_overlay.dart';
import 'package:shotti_app/features/camera/presentation/widgets/viewfinder_grid_overlay.dart';
import 'package:shotti_app/features/pose_guidance/presentation/pose_guidance_controller.dart';
import 'package:shotti_app/features/pose_guidance/presentation/widgets/mascot_guidance_pill.dart';
import 'package:shotti_app/features/recreations/domain/recreation_pair.dart';
import 'package:shotti_app/features/recreations/presentation/recreations_controller.dart';

enum _ViewfinderDragMode { none, zoom, brightness }

/// Studio Camera screen framed cleanly with:
/// - Outer top bar (`Close` · `Shotti` watermark title · `Burger Menu`)
/// - Rounded viewfinder card (`Flash`, `Zoom 1x/2x/4x`, `Switch Lens`, tap focus & brightness)
/// - Outer bottom deck (`Gallery` · `Shutter` · `Ghost` · `Outline`)
class CameraScreen extends ConsumerStatefulWidget {
  const CameraScreen({super.key});

  @override
  ConsumerState<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends ConsumerState<CameraScreen>
    with WidgetsBindingObserver {
  CameraViewMode _viewMode = CameraViewMode.normal;
  bool _isMenuOpen = false;
  bool _showShutterBlink = false;

  bool _showCoachToast = false;
  String? _coachHeadline;
  String? _coachSubtitle;
  Timer? _coachTimer;

  Timer? _countdownTimer;
  int? _countdownRemaining;

  Offset? _focusPoint;
  int _focusPulseId = 0;
  bool _isFocusReticleVisible = false;
  bool _isDraggingExposure = false;
  bool _hasAdjustedBrightness = false;
  Timer? _focusHideTimer;
  _ViewfinderDragMode _dragMode = _ViewfinderDragMode.none;
  double _pinchBaseZoom = 1.0;
  bool _isDraggingGuide = false;
  bool _isOverRemoveZone = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final notifier = ref.read(cameraControllerProvider.notifier);
      notifier.initialize();
      if (ref.read(cameraControllerProvider).hasReference) {
        _triggerCoachToast(
          headline: 'Drag or pinch guide to fit',
          subtitle: 'Stays off your saved photo',
        );
      }
    });
  }

  @override
  void dispose() {
    _coachTimer?.cancel();
    _countdownTimer?.cancel();
    _focusHideTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _scheduleFocusReticleFade() {
    _focusHideTimer?.cancel();
    _focusHideTimer = Timer(const Duration(milliseconds: 3200), () {
      if (mounted && !_isDraggingExposure) {
        setState(() => _isFocusReticleVisible = false);
      }
    });
  }

  void _onViewfinderTapUp(
    TapUpDetails details,
    Size viewportSize,
    Rect activeFrame,
    CameraNotifier notifier,
  ) {
    final pos = details.localPosition;
    if (!activeFrame.contains(pos) || viewportSize.isEmpty) return;

    HapticFeedback.selectionClick();
    final isLocked = ref.read(cameraControllerProvider).isExposureLocked;
    setState(() {
      _focusPoint = pos;
      _focusPulseId++;
      _isFocusReticleVisible = true;
      if (!isLocked) {
        _hasAdjustedBrightness = false;
      }
    });
    _scheduleFocusReticleFade();

    final normalized = Offset(
      (pos.dx / viewportSize.width).clamp(0.0, 1.0),
      (pos.dy / viewportSize.height).clamp(0.0, 1.0),
    );
    notifier.setFocusAndExposurePoint(normalized);
  }

  void _applyExposureDelta(double delta, CameraNotifier notifier) {
    _focusHideTimer?.cancel();
    final shouldRevealLock = !_hasAdjustedBrightness && delta.abs() > 0.002;
    if (shouldRevealLock || !_isFocusReticleVisible) {
      setState(() {
        if (shouldRevealLock) {
          _hasAdjustedBrightness = true;
        }
        _isFocusReticleVisible = true;
      });
    }
    final cur = ref.read(cameraControllerProvider).exposureNormalized;
    notifier.setExposureNormalized((cur + delta).clamp(-1.0, 1.0));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycleState) {
    final notifier = ref.read(cameraControllerProvider.notifier);
    if (lifecycleState == AppLifecycleState.paused) {
      _cancelCountdown();
      notifier.pauseCamera();
    } else if (lifecycleState == AppLifecycleState.resumed) {
      notifier.resumeCamera();
    }
  }

  void _toggleMenu() {
    HapticFeedback.selectionClick();
    setState(() => _isMenuOpen = !_isMenuOpen);
  }

  void _closeMenu() {
    if (_isMenuOpen) {
      HapticFeedback.selectionClick();
      setState(() => _isMenuOpen = false);
    }
  }

  void _onModeRailChanged(
    CameraViewMode nextMode,
    CameraState cameraState,
    CameraNotifier notifier,
  ) {
    setState(() => _viewMode = nextMode);

    if (nextMode == CameraViewMode.ghost) {
      notifier.setDisplayMode(OverlayDisplayMode.ghost);
      if (!cameraState.hasReference) {
        _triggerCoachToast(
          headline: 'Ghost mode',
          subtitle: 'Pick a photo in Gallery to overlay',
          duration: const Duration(milliseconds: 1600),
        );
      }
    } else if (nextMode == CameraViewMode.outline) {
      notifier.setDisplayMode(OverlayDisplayMode.outline);
      if (!cameraState.hasReference) {
        _triggerCoachToast(
          headline: 'Outline mode',
          subtitle: 'Pick a photo in Gallery to overlay',
          duration: const Duration(milliseconds: 1600),
        );
      }
    }
  }

  void _cycleZoomPreset(CameraState cameraState, CameraNotifier notifier) {
    HapticFeedback.selectionClick();
    final minZ = cameraState.minZoomLevel;
    final maxZ = cameraState.maxZoomLevel < minZ
        ? minZ
        : cameraState.maxZoomLevel;
    final current = notifier.liveZoomNotifier.value;

    final presets = <double>[1.0];
    if (maxZ >= 1.95) presets.add(2.0);
    if (maxZ >= 3.8) presets.add(4.0);

    double next = presets.first;
    for (final p in presets) {
      if (p > current + 0.15) {
        next = p;
        break;
      }
    }
    notifier.jumpZoomTo(next.clamp(minZ, maxZ).toDouble());
  }

  void _triggerCoachToast({
    required String headline,
    required String subtitle,
    Duration duration = const Duration(milliseconds: 2200),
  }) {
    _coachTimer?.cancel();
    if (!mounted) return;
    setState(() {
      _coachHeadline = headline;
      _coachSubtitle = subtitle;
      _showCoachToast = true;
    });
    _coachTimer = Timer(duration, () {
      if (mounted) {
        setState(() => _showCoachToast = false);
      }
    });
  }

  void _dismissCoachToast() {
    _coachTimer?.cancel();
    if (mounted && _showCoachToast) {
      setState(() => _showCoachToast = false);
    }
  }

  void _cancelCountdown() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
    if (mounted && _countdownRemaining != null) {
      setState(() => _countdownRemaining = null);
    }
  }

  Future<void> _onShutterPressed() async {
    if (_countdownRemaining != null) {
      HapticFeedback.selectionClick();
      _cancelCountdown();
      return;
    }

    final timerSeconds = ref.read(cameraControllerProvider).timerSeconds;
    if (timerSeconds > 0) {
      HapticFeedback.selectionClick();
      setState(() => _countdownRemaining = timerSeconds);
      _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        final current = _countdownRemaining ?? 0;
        if (current <= 1) {
          timer.cancel();
          _countdownTimer = null;
          setState(() => _countdownRemaining = null);
          _executeCapture();
        } else {
          HapticFeedback.selectionClick();
          setState(() => _countdownRemaining = current - 1);
        }
      });
      return;
    }

    await _executeCapture();
  }

  Future<void> _executeCapture() async {
    final notifier = ref.read(cameraControllerProvider.notifier);
    final selectedFilter = ref.read(cameraControllerProvider).selectedFilter;

    if (mounted && !AppMotion.reduceMotion(context)) {
      setState(() => _showShutterBlink = true);
      Future<void>.delayed(const Duration(milliseconds: 110), () {
        if (mounted) setState(() => _showShutterBlink = false);
      });
    }

    final capturedPath = await notifier.takePicture();
    if (capturedPath != null && mounted) {
      context.push(
        '/review',
        extra: <String, Object?>{
          'path': capturedPath,
          'filter': selectedFilter,
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<CameraState>(cameraControllerProvider, (prev, next) {
      final hadRef = prev?.hasReference ?? false;
      final prevId = prev?.referenceImage?.id;
      final nextId = next.referenceImage?.id;
      if (next.hasReference && (!hadRef || prevId != nextId)) {
        if (_viewMode == CameraViewMode.normal) {
          setState(() => _viewMode = CameraViewMode.ghost);
          ref
              .read(cameraControllerProvider.notifier)
              .setDisplayMode(OverlayDisplayMode.ghost);
        }
        _triggerCoachToast(
          headline: next.referenceImage?.title ?? 'Guide ready',
          subtitle: 'Drag or pinch guide to line up',
        );
      } else if (hadRef && !next.hasReference) {
        if (_viewMode != CameraViewMode.normal ||
            _isDraggingGuide ||
            _isOverRemoveZone) {
          setState(() {
            _viewMode = CameraViewMode.normal;
            _isDraggingGuide = false;
            _isOverRemoveZone = false;
          });
        }
        _dismissCoachToast();
      }
      if (prev?.selectedCameraIndex != next.selectedCameraIndex) {
        _focusHideTimer?.cancel();
        if (_isFocusReticleVisible ||
            _focusPoint != null ||
            _hasAdjustedBrightness) {
          setState(() {
            _isFocusReticleVisible = false;
            _focusPoint = null;
            _hasAdjustedBrightness = false;
          });
        }
      }
    });

    final cameraState = ref.watch(cameraControllerProvider);
    final notifier = ref.read(cameraControllerProvider.notifier);
    final cameraService = ref.watch(cameraServiceProvider);
    final poseState = ref.watch(poseGuidanceControllerProvider);
    final recentShots =
        ref.watch(recreationsControllerProvider).value ?? const [];

    final showLiveOverlays =
        cameraState.isInitialized &&
        !cameraState.isLoading &&
        cameraState.errorMessage == null;

    final isLocked = cameraState.overlayTransform.isLocked;
    final isFlipped = cameraState.overlayTransform.isFlippedHorizontally;
    final showGuideOverlay =
        cameraState.hasReference && _viewMode != CameraViewMode.normal;
    final activeFilter = cameraState.selectedFilter.toColorFilter(1.0);
    final fallbackRecentPath = _resolveRecentPreviewPath(
      cameraState,
      recentShots,
    );

    final mediaPadding = MediaQuery.paddingOf(context);
    final headerReservedHeight = mediaPadding.top + 60.0;

    return Theme(
      data: AppTheme.cameraDarkTheme.copyWith(
        splashColor: Colors.white.withValues(alpha: 0.14),
        highlightColor: Colors.transparent,
        hoverColor: Colors.transparent,
        focusColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: AppColors.cameraBackground,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Base 3-part vertical structure matching dark-canvas framed camera layout
            Column(
              children: [
                SizedBox(height: headerReservedHeight),

                // Center: Adaptive Rounded Viewfinder (retains 26px rounded corners across all ratios)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final maxW = constraints.maxWidth;
                        final maxH = constraints.maxHeight;
                        final targetRatio =
                            cameraState.aspectRatio.portraitAspectRatio;

                        double frameW = maxW;
                        double frameH = maxH;
                        if (targetRatio != null && maxW > 0 && maxH > 0) {
                          if (maxW / maxH > targetRatio) {
                            frameH = maxH;
                            frameW = maxH * targetRatio;
                          } else {
                            frameW = maxW;
                            frameH = maxW / targetRatio;
                          }
                        }

                        final hPad = ((maxW - frameW) / 2).clamp(0.0, maxW);
                        final vMargin = (maxH - frameH).clamp(0.0, maxH);
                        final topPad = targetRatio == null ? 0.0 : vMargin / 2;
                        final bottomPad = topPad;
                        final duration = AppMotion.resolveDuration(
                          context,
                          AppMotion.transition,
                        );
                        final activeSize = Size(frameW, frameH);
                        final activeRect = Offset.zero & activeSize;

                        return Stack(
                          fit: StackFit.expand,
                          children: [
                            AnimatedPositioned(
                              duration: duration,
                              curve: AppMotion.easeOutExpo,
                              left: hPad,
                              right: hPad,
                              top: topPad,
                              bottom: bottomPad,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(26),
                                child: Container(
                                  color: Colors.black,
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      // 1. Live Hardware Viewfinder (with active filter preview)
                                      activeFilter == null
                                          ? CameraViewfinder(
                                              controller:
                                                  cameraService.controller,
                                              isInitialized:
                                                  cameraState.isInitialized,
                                              isLoading: cameraState.isLoading,
                                              errorMessage:
                                                  cameraState.errorMessage,
                                              onRetry: notifier.initialize,
                                            )
                                          : ColorFiltered(
                                              colorFilter: activeFilter,
                                              child: CameraViewfinder(
                                                controller:
                                                    cameraService.controller,
                                                isInitialized:
                                                    cameraState.isInitialized,
                                                isLoading:
                                                    cameraState.isLoading,
                                                errorMessage:
                                                    cameraState.errorMessage,
                                                onRetry: notifier.initialize,
                                              ),
                                            ),

                                      // 1.5 Tap-to-focus, Pinch-to-zoom & Brightness Drag
                                      if (showLiveOverlays)
                                        GestureDetector(
                                          behavior: HitTestBehavior.translucent,
                                          onTapUp: (details) =>
                                              _onViewfinderTapUp(
                                                details,
                                                activeSize,
                                                activeRect,
                                                notifier,
                                              ),
                                          onScaleStart: (details) {
                                            if (details.pointerCount >= 2) {
                                              notifier.cancelZoomAnimation();
                                              _dragMode =
                                                  _ViewfinderDragMode.zoom;
                                              _pinchBaseZoom = notifier
                                                  .liveZoomNotifier
                                                  .value;
                                            } else if (details.pointerCount ==
                                                    1 &&
                                                (_isFocusReticleVisible ||
                                                    cameraState
                                                        .isExposureLocked)) {
                                              _dragMode = _ViewfinderDragMode
                                                  .brightness;
                                              _focusHideTimer?.cancel();
                                              setState(() {
                                                _isDraggingExposure = true;
                                                _isFocusReticleVisible = true;
                                              });
                                            } else {
                                              _dragMode =
                                                  _ViewfinderDragMode.none;
                                            }
                                          },
                                          onScaleUpdate: (details) {
                                            if (details.pointerCount >= 2) {
                                              if (_dragMode !=
                                                  _ViewfinderDragMode.zoom) {
                                                notifier.cancelZoomAnimation();
                                                _dragMode =
                                                    _ViewfinderDragMode.zoom;
                                                _pinchBaseZoom = notifier
                                                    .liveZoomNotifier
                                                    .value;
                                                setState(() {
                                                  _isDraggingExposure = false;
                                                });
                                              }
                                              final curvedScale = math.pow(
                                                details.scale.clamp(0.2, 8.0),
                                                1.25,
                                              );
                                              notifier.setZoomLevel(
                                                _pinchBaseZoom * curvedScale,
                                                commitToState: false,
                                              );
                                            } else if (_dragMode ==
                                                _ViewfinderDragMode
                                                    .brightness) {
                                              _applyExposureDelta(
                                                -details.focalPointDelta.dy /
                                                    220.0,
                                                notifier,
                                              );
                                            }
                                          },
                                          onScaleEnd: (_) {
                                            if (_dragMode ==
                                                _ViewfinderDragMode
                                                    .brightness) {
                                              setState(
                                                () =>
                                                    _isDraggingExposure = false,
                                              );
                                              _scheduleFocusReticleFade();
                                            } else if (_dragMode ==
                                                _ViewfinderDragMode.zoom) {
                                              notifier.commitZoomState();
                                            }
                                            _dragMode =
                                                _ViewfinderDragMode.none;
                                          },
                                        ),

                                      // 2. Ghost / Outline Overlay Layer
                                      if (showGuideOverlay)
                                        GhostOverlayLayer(
                                          key: ValueKey(
                                            cameraState.referenceImage!.id,
                                          ),
                                          reference:
                                              cameraState.referenceImage!,
                                          transform:
                                              cameraState.overlayTransform,
                                          comparisonResult:
                                              poseState.comparisonResult,
                                          referencePose:
                                              poseState.referencePose,
                                          isPeekingLive: false,
                                          onOffsetDelta: (delta, size) =>
                                              notifier.updateOffsetDelta(
                                                delta,
                                                size,
                                              ),
                                          onScaleChanged: (scale) =>
                                              notifier.setScale(scale),
                                          onDragActiveChanged: (isDragging) {
                                            if (_isDraggingGuide !=
                                                isDragging) {
                                              setState(() {
                                                _isDraggingGuide = isDragging;
                                                if (!isDragging) {
                                                  _isOverRemoveZone = false;
                                                }
                                              });
                                            }
                                          },
                                          onRemoveZoneHoverChanged: (hovered) {
                                            if (_isOverRemoveZone != hovered) {
                                              if (hovered) {
                                                HapticFeedback.mediumImpact();
                                              }
                                              setState(
                                                () =>
                                                    _isOverRemoveZone = hovered,
                                              );
                                            }
                                          },
                                          onDragEnded: (shouldRemove) {
                                            if (shouldRemove) {
                                              HapticFeedback.heavyImpact();
                                              notifier.clearReference();
                                              _dismissCoachToast();
                                            }
                                          },
                                        ),

                                      // 3. Grid & Horizon Leveler inside rounded frame
                                      IgnorePointer(
                                        child: Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            if (showLiveOverlays &&
                                                cameraState.isGridEnabled)
                                              const ViewfinderGridOverlay(),
                                            if (showLiveOverlays &&
                                                cameraState.isLevelerEnabled)
                                              const HorizonLevelOverlay(),
                                          ],
                                        ),
                                      ),

                                      // 4. Tap-to-Focus reticle + brightness slider + top lock
                                      if (showLiveOverlays &&
                                          _focusPoint != null &&
                                          !_isMenuOpen)
                                        FocusExposureReticle(
                                          viewportSize: Size(
                                            frameW,
                                            frameH.clamp(170.0, maxH),
                                          ),
                                          focalPoint: _focusPoint!,
                                          exposureNormalized:
                                              cameraState.exposureNormalized,
                                          isExposureLocked:
                                              cameraState.isExposureLocked,
                                          showLockControl:
                                              _hasAdjustedBrightness,
                                          pulseId: _focusPulseId,
                                          isVisible: _isFocusReticleVisible,
                                          isActivelyDragging:
                                              _isDraggingExposure,
                                          onExposureDelta: (delta) =>
                                              _applyExposureDelta(
                                                delta,
                                                notifier,
                                              ),
                                          onDragStateChanged: (dragging) {
                                            setState(
                                              () => _isDraggingExposure =
                                                  dragging,
                                            );
                                            if (dragging) {
                                              _focusHideTimer?.cancel();
                                            } else {
                                              _scheduleFocusReticleFade();
                                            }
                                          },
                                          onToggleLock: () async {
                                            await notifier.toggleExposureLock();
                                            _scheduleFocusReticleFade();
                                          },
                                        ),

                                      // Top-left frosted mini guide pill with instant 1-tap remove (×)
                                      if (cameraState.hasReference &&
                                          !_isMenuOpen)
                                        Positioned(
                                          top: 14,
                                          left: 14,
                                          child: _ActiveGuideMiniPill(
                                            reference:
                                                cameraState.referenceImage!,
                                            isLocked: isLocked,
                                            onOpenGallery: notifier
                                                .importReferenceFromGallery,
                                            onToggleLock: () {
                                              HapticFeedback.selectionClick();
                                              notifier.toggleLock();
                                            },
                                            onClear: () {
                                              HapticFeedback.selectionClick();
                                              notifier.clearReference();
                                              _dismissCoachToast();
                                            },
                                          ),
                                        ),

                                      // Ephemeral Mascot Coach Toast inside viewfinder
                                      Positioned(
                                        top: cameraState.hasReference ? 64 : 14,
                                        left: 62,
                                        right: 62,
                                        child: IgnorePointer(
                                          ignoring: !_showCoachToast,
                                          child: Align(
                                            alignment: Alignment.topCenter,
                                            child: GestureDetector(
                                              onTap: _dismissCoachToast,
                                              child: AnimatedOpacity(
                                                opacity: _showCoachToast
                                                    ? 1.0
                                                    : 0.0,
                                                duration:
                                                    AppMotion.resolveDuration(
                                                      context,
                                                      AppMotion.state,
                                                    ),
                                                curve: AppMotion.easeOutExpo,
                                                child: AnimatedSlide(
                                                  offset: _showCoachToast
                                                      ? Offset.zero
                                                      : const Offset(0, -0.18),
                                                  duration:
                                                      AppMotion.resolveDuration(
                                                        context,
                                                        AppMotion.transition,
                                                      ),
                                                  curve: AppMotion.easeOutExpo,
                                                  child: MascotGuidancePill(
                                                    result: poseState
                                                        .comparisonResult,
                                                    hasActiveReference:
                                                        cameraState
                                                            .hasReference,
                                                    isLocked: isLocked,
                                                    isPeekingLive: false,
                                                    headlineOverride:
                                                        _coachHeadline,
                                                    subtitleOverride:
                                                        _coachSubtitle,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),

                                      // Top-right stacked 3 circular viewfinder tools (Flash · 1x/2x/4x Zoom · Switch Lens)
                                      if (!_isMenuOpen)
                                        Positioned(
                                          top: 14,
                                          right: 14,
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              _ViewfinderCircleButton(
                                                key: const Key(
                                                  'camera_flash_button',
                                                ),
                                                icon: cameraState.isFlashOn
                                                    ? Icons.flash_on_rounded
                                                    : Icons.flash_off_rounded,
                                                iconColor: cameraState.isFlashOn
                                                    ? AppColors.sunbeam
                                                    : Colors.white,
                                                isActive: cameraState.isFlashOn,
                                                activeColor: AppColors.sunbeam,
                                                semanticLabel:
                                                    'Toggle camera flash',
                                                tooltip: cameraState.isFlashOn
                                                    ? 'Flash on'
                                                    : 'Flash off',
                                                onTap: () {
                                                  HapticFeedback.selectionClick();
                                                  notifier.toggleFlash();
                                                },
                                              ),
                                              const SizedBox(height: 10),
                                              _ViewfinderZoomCycleButton(
                                                zoomListenable:
                                                    notifier.liveZoomNotifier,
                                                onTap: () => _cycleZoomPreset(
                                                  cameraState,
                                                  notifier,
                                                ),
                                              ),
                                              const SizedBox(height: 10),
                                              _ViewfinderCircleButton(
                                                key: const Key(
                                                  'camera_switch_lens_button',
                                                ),
                                                icon: Icons.sync_rounded,
                                                iconSize: 22,
                                                semanticLabel:
                                                    'Switch camera lens',
                                                tooltip: 'Switch camera lens',
                                                onTap: notifier.switchCamera,
                                              ),
                                            ],
                                          ),
                                        ),

                                      // Symmetrically centered Guide Opacity Dock when Ghost/Outline guide is active
                                      if (showGuideOverlay && !_isMenuOpen)
                                        Positioned(
                                          left: 0,
                                          right: 0,
                                          bottom: 50,
                                          child: IgnorePointer(
                                            ignoring: _isDraggingGuide,
                                            child: AnimatedOpacity(
                                              opacity: _isDraggingGuide
                                                  ? 0.0
                                                  : 1.0,
                                              duration:
                                                  AppMotion.resolveDuration(
                                                    context,
                                                    AppMotion.state,
                                                  ),
                                              curve: AppMotion.easeOutExpo,
                                              child: GhostOpacityDock(
                                                transform: cameraState
                                                    .overlayTransform,
                                                onOpacityChanged:
                                                    notifier.setOpacity,
                                                onToggleVisibility:
                                                    notifier.toggleVisibility,
                                              ),
                                            ),
                                          ),
                                        ),

                                      // Noticeable centered Ghost · Normal · Outline rail above Shutter
                                      if (!_isMenuOpen)
                                        Positioned(
                                          left: 0,
                                          right: 0,
                                          bottom: 8,
                                          child: Center(
                                            child: IgnorePointer(
                                              ignoring: _isDraggingGuide,
                                              child: AnimatedOpacity(
                                                opacity: _isDraggingGuide
                                                    ? 0.0
                                                    : 1.0,
                                                duration:
                                                    AppMotion.resolveDuration(
                                                      context,
                                                      AppMotion.state,
                                                    ),
                                                curve: AppMotion.easeOutExpo,
                                                child: AnimatedScale(
                                                  scale: _isDraggingGuide
                                                      ? 0.92
                                                      : 1.0,
                                                  duration:
                                                      AppMotion.resolveDuration(
                                                        context,
                                                        AppMotion.state,
                                                      ),
                                                  curve: AppMotion.easeOutExpo,
                                                  child: CameraModeBar(
                                                    activeMode: _viewMode,
                                                    onModeChanged: (mode) =>
                                                        _onModeRailChanged(
                                                          mode,
                                                          cameraState,
                                                          notifier,
                                                        ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),

                                      // Drag-to-remove ("toss away") drop zone shown cleanly in place of modes while dragging
                                      if (showGuideOverlay && !_isMenuOpen)
                                        Positioned(
                                          left: 0,
                                          right: 0,
                                          bottom: 12,
                                          child: IgnorePointer(
                                            child: Center(
                                              child: _DragRemoveDropTarget(
                                                visible: _isDraggingGuide,
                                                isHovered: _isOverRemoveZone,
                                              ),
                                            ),
                                          ),
                                        ),

                                      // Timer Countdown Overlay (centered cleanly inside rounded card)
                                      if (_countdownRemaining != null)
                                        Container(
                                          color: Colors.black.withValues(
                                            alpha: 0.32,
                                          ),
                                          alignment: Alignment.center,
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                '$_countdownRemaining',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 78,
                                                  fontWeight: FontWeight.w800,
                                                  fontFeatures: AppTypography
                                                      .tabularFigures,
                                                ),
                                              ),
                                              const SizedBox(height: 8),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 14,
                                                      vertical: 6,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: Colors.black
                                                      .withValues(alpha: 0.65),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        AppTheme.radiusFull,
                                                      ),
                                                ),
                                                child: const Text(
                                                  'Tap shutter to cancel',
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),

                                      // Crisp Shutter Blink
                                      IgnorePointer(
                                        child: AnimatedOpacity(
                                          opacity: _showShutterBlink
                                              ? 0.65
                                              : 0.0,
                                          duration: const Duration(
                                            milliseconds: 90,
                                          ),
                                          child: Container(color: Colors.white),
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
                    ),
                  ),
                ),

                // Bottom Horizontal Filter & Shutter Carousel: [Gallery] (Shutter) [Warm] [Kindred]...
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(0, 12, 0, 10),
                    child: BottomModeCarousel(
                      controller: cameraService.controller,
                      selectedFilter: cameraState.selectedFilter,
                      onFilterChanged: notifier.setFilter,
                      onCapturePressed: _onShutterPressed,
                      isInitialized: cameraState.isInitialized,
                      isCapturing: cameraState.isCapturing,
                      countdownRemaining: _countdownRemaining,
                      hasActiveGuide: showGuideOverlay,
                      reference: cameraState.referenceImage,
                      recentPhotoPath: fallbackRecentPath,
                      onGalleryTap: notifier.importReferenceFromGallery,
                    ),
                  ),
                ),
              ],
            ),

            // Combined Studio Burger Dropdown Menu Sheet
            if (_isMenuOpen) ...[
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: _closeMenu,
                  child: Container(color: Colors.black.withValues(alpha: 0.42)),
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: _StudioBurgerSheet(
                  topClearance: headerReservedHeight,
                  selectedRatio: cameraState.aspectRatio,
                  timerSeconds: cameraState.timerSeconds,
                  isGridEnabled: cameraState.isGridEnabled,
                  isLocked: isLocked,
                  isFlipped: isFlipped,
                  onSelectRatio: (ratio) {
                    HapticFeedback.selectionClick();
                    notifier.setAspectRatio(ratio);
                  },
                  onSelectTimer: (seconds) {
                    HapticFeedback.selectionClick();
                    notifier.setTimerSeconds(seconds);
                  },
                  onToggleGrid: () {
                    HapticFeedback.selectionClick();
                    notifier.toggleGrid();
                  },
                  onToggleLock: () {
                    HapticFeedback.selectionClick();
                    notifier.toggleLock();
                  },
                  onToggleFlip: () {
                    HapticFeedback.selectionClick();
                    notifier.toggleHorizontalFlip();
                  },
                  onReset: () {
                    HapticFeedback.selectionClick();
                    notifier.resetGeometry();
                    _triggerCoachToast(
                      headline: 'Guide centered',
                      subtitle: 'Position & scale reset cleanly',
                    );
                  },
                ),
              ),
            ],

            // Outer Top Header: [Close X]   Shotti   [Burger / X]
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                  child: Row(
                    children: [
                      _HeaderCircleButton(
                        icon: Icons.chevron_left_rounded,
                        iconWidget: const Icon(
                          Icons.chevron_left_rounded,
                          size: 26,
                          color: Colors.white,
                        ),
                        semanticLabel: 'Go back',
                        tooltip: 'Back',
                        onTap: () {
                          _cancelCountdown();
                          _dismissCoachToast();
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go('/home');
                          }
                        },
                      ),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'Shotti',
                              maxLines: 1,
                              softWrap: false,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 21,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.4,
                              ),
                            ),
                            if (cameraState.hasReference) ...[
                              const SizedBox(height: 1),
                              Text(
                                cameraState.referenceImage?.title ??
                                    'Guide active',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white54,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      _HeaderCircleButton(
                        key: const Key('camera_ratio_button'),
                        icon: Icons.close_rounded,
                        iconWidget: _isMenuOpen
                            ? const Icon(
                                Icons.close_rounded,
                                size: 20,
                                color: Colors.white,
                              )
                            : const CustomPaint(
                                size: Size(16, 13),
                                painter: _RatioMenuIconPainter(
                                  color: Colors.white,
                                ),
                              ),
                        semanticLabel: _isMenuOpen
                            ? 'Close studio menu'
                            : 'Open studio menu',
                        tooltip: _isMenuOpen ? 'Close menu' : 'Menu & tools',
                        isActive: _isMenuOpen,
                        onTap: _toggleMenu,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Top header circular button matching the clean dark-slate reference buttons.
class _HeaderCircleButton extends StatelessWidget {
  const _HeaderCircleButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
    this.iconWidget,
    this.tooltip,
    this.isActive = false,
  });

  final IconData icon;
  final Widget? iconWidget;
  final String semanticLabel;
  final VoidCallback onTap;
  final String? tooltip;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final child = Semantics(
      button: true,
      label: semanticLabel,
      child: Material(
        type: MaterialType.transparency,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          customBorder: const CircleBorder(),
          canRequestFocus: false,
          focusColor: Colors.transparent,
          hoverColor: Colors.transparent,
          highlightColor: Colors.transparent,
          splashColor: Colors.white.withValues(alpha: 0.16),
          onTap: onTap,
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isActive
                  ? Colors.white.withValues(alpha: 0.22)
                  : Colors.white.withValues(alpha: 0.14),
            ),
            alignment: Alignment.center,
            child: iconWidget ?? Icon(icon, size: 20, color: Colors.white),
          ),
        ),
      ),
    );

    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: child);
    }
    return child;
  }
}

/// Clean semi-transparent smoke-grey circular button inside the viewfinder card.
class _ViewfinderCircleButton extends StatelessWidget {
  const _ViewfinderCircleButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
    this.tooltip,
    this.iconColor = Colors.white,
    this.iconSize = 20,
    this.isActive = false,
    this.activeColor = AppColors.sunbeam,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback onTap;
  final String? tooltip;
  final Color iconColor;
  final double iconSize;
  final bool isActive;
  final Color activeColor;

  @override
  Widget build(BuildContext context) {
    final child = Semantics(
      button: true,
      label: semanticLabel,
      child: Material(
        type: MaterialType.transparency,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          customBorder: const CircleBorder(),
          canRequestFocus: false,
          focusColor: Colors.transparent,
          hoverColor: Colors.transparent,
          highlightColor: Colors.transparent,
          splashColor: Colors.white.withValues(alpha: 0.18),
          onTap: onTap,
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isActive
                  ? activeColor.withValues(alpha: 0.28)
                  : const Color(0x7828282C),
              border: Border.all(
                color: isActive
                    ? activeColor.withValues(alpha: 0.35)
                    : Colors.white.withValues(alpha: 0.08),
                width: 0.6,
              ),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: iconSize, color: iconColor),
          ),
        ),
      ),
    );

    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: child);
    }
    return child;
  }
}

/// Circular zoom cycler (`1x` → `2x` → `4x` → `1x`) matching the viewfinder circle buttons.
class _ViewfinderZoomCycleButton extends StatelessWidget {
  const _ViewfinderZoomCycleButton({
    required this.zoomListenable,
    required this.onTap,
  });

  final ValueListenable<double> zoomListenable;
  final VoidCallback onTap;

  String _numericPart(double zoom) {
    final rounded = (zoom * 10).round() / 10.0;
    if ((rounded - rounded.roundToDouble()).abs() < 0.05) {
      return '${rounded.round()}';
    }
    return rounded.toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: zoomListenable,
      builder: (context, zoom, _) {
        final numberText = _numericPart(zoom);
        final isZoomed = (zoom - 1.0).abs() > 0.08;
        final color = isZoomed ? AppColors.sunbeam : Colors.white;

        return Semantics(
          button: true,
          label: 'Zoom ${numberText}x, tap to cycle 1x, 2x, 4x',
          child: Tooltip(
            message: 'Zoom (${numberText}x)',
            child: Material(
              type: MaterialType.transparency,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                key: const Key('camera_zoom_cycle_button'),
                customBorder: const CircleBorder(),
                canRequestFocus: false,
                focusColor: Colors.transparent,
                hoverColor: Colors.transparent,
                highlightColor: Colors.transparent,
                splashColor: Colors.white.withValues(alpha: 0.18),
                onTap: onTap,
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0x7828282C),
                    border: Border.all(
                      color: isZoomed
                          ? AppColors.sunbeam.withValues(alpha: 0.28)
                          : Colors.white.withValues(alpha: 0.08),
                      width: 0.6,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 110),
                    switchInCurve: AppMotion.easeOutExpo,
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: ScaleTransition(
                        scale: Tween<double>(
                          begin: 0.86,
                          end: 1.0,
                        ).animate(anim),
                        child: child,
                      ),
                    ),
                    child: RichText(
                      key: ValueKey(numberText),
                      maxLines: 1,
                      softWrap: false,
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: numberText,
                            style: TextStyle(
                              color: color,
                              fontSize: 13.0,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.4,
                              height: 1.0,
                            ),
                          ),
                          TextSpan(
                            text: 'x',
                            style: TextStyle(
                              color: color.withValues(alpha: 0.88),
                              fontSize: 10.0,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.2,
                              height: 1.0,
                            ),
                          ),
                        ],
                      ),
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

/// Combined top Burger Menu Sheet housing Ratio, Timer, and Guide Tools.
class _StudioBurgerSheet extends StatelessWidget {
  const _StudioBurgerSheet({
    required this.topClearance,
    required this.selectedRatio,
    required this.timerSeconds,
    required this.isGridEnabled,
    required this.isLocked,
    required this.isFlipped,
    required this.onSelectRatio,
    required this.onSelectTimer,
    required this.onToggleGrid,
    required this.onToggleLock,
    required this.onToggleFlip,
    required this.onReset,
  });

  final double topClearance;
  final CameraAspectRatio selectedRatio;
  final int timerSeconds;
  final bool isGridEnabled;
  final bool isLocked;
  final bool isFlipped;
  final ValueChanged<CameraAspectRatio> onSelectRatio;
  final ValueChanged<int> onSelectTimer;
  final VoidCallback onToggleGrid;
  final VoidCallback onToggleLock;
  final VoidCallback onToggleFlip;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(26)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(18, topClearance + 4, 18, 16),
          decoration: BoxDecoration(
            color: AppColors.cameraSurface.withValues(alpha: 0.94),
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(26),
            ),
            border: Border(
              bottom: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Ratio Row
              Row(
                children: CameraAspectRatio.values.map((ratio) {
                  final active = ratio == selectedRatio;
                  return Expanded(
                    child: _FlatSheetAction(
                      label: ratio.label,
                      isSelected: active,
                      accent: AppColors.studioMint,
                      onTap: () => onSelectRatio(ratio),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 6),
              Divider(color: Colors.white.withValues(alpha: 0.08), height: 1),
              const SizedBox(height: 6),

              // 2. Timer Row aligned vertically under Ratio columns ([⏱] · Off · 3s · 10s)
              Row(
                children: [
                  Expanded(
                    child: Center(
                      child: Icon(
                        Icons.timer_outlined,
                        size: 18,
                        color: timerSeconds > 0
                            ? AppColors.lavender400
                            : Colors.white54,
                      ),
                    ),
                  ),
                  for (final sec in const [0, 3, 10])
                    Expanded(
                      child: _FlatSheetAction(
                        label: sec == 0 ? 'Off' : '${sec}s',
                        isSelected: timerSeconds == sec,
                        accent: AppColors.lavender400,
                        onTap: () => onSelectTimer(sec),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Divider(color: Colors.white.withValues(alpha: 0.08), height: 1),
              const SizedBox(height: 8),

              // 3. Combined Alignment Tools Row
              Row(
                children: [
                  Expanded(
                    child: _CompactLabeledToolButton(
                      key: const Key('camera_grid_button'),
                      icon: Icons.grid_3x3_rounded,
                      label: 'Grid',
                      tooltip: 'Grid',
                      isSelected: isGridEnabled,
                      accent: AppColors.coralVibrant,
                      onTap: onToggleGrid,
                    ),
                  ),
                  Expanded(
                    child: _CompactLabeledToolButton(
                      key: const Key('camera_lock_button'),
                      icon: isLocked
                          ? Icons.lock_rounded
                          : Icons.lock_open_rounded,
                      label: isLocked ? 'Unlock' : 'Lock',
                      tooltip: isLocked ? 'Unlock guide' : 'Lock guide',
                      isSelected: isLocked,
                      accent: AppColors.sunbeam,
                      onTap: onToggleLock,
                    ),
                  ),
                  Expanded(
                    child: _CompactLabeledToolButton(
                      key: const Key('camera_flip_guide_button'),
                      icon: Icons.swap_horiz_rounded,
                      label: 'Mirror',
                      tooltip: 'Mirror guide',
                      isSelected: isFlipped,
                      accent: AppColors.lavender400,
                      onTap: onToggleFlip,
                    ),
                  ),
                  Expanded(
                    child: _CompactLabeledToolButton(
                      key: const Key('camera_reset_button'),
                      icon: Icons.restart_alt_rounded,
                      label: 'Reset',
                      tooltip: 'Reset guide',
                      isSelected: false,
                      accent: AppColors.sunbeam,
                      onTap: onReset,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Top-left frosted mini guide pill showing the active reference thumbnail and
/// an instant `×` button to dismiss it without reopening Gallery.
class _ActiveGuideMiniPill extends StatelessWidget {
  const _ActiveGuideMiniPill({
    required this.reference,
    required this.isLocked,
    required this.onOpenGallery,
    required this.onToggleLock,
    required this.onClear,
  });

  final ReferenceImage reference;
  final bool isLocked;
  final VoidCallback onOpenGallery;
  final VoidCallback onToggleLock;
  final VoidCallback onClear;

  Widget _buildThumbnail() {
    if (reference.isAsset && reference.filePath.isEmpty) {
      return Image.asset(
        reference.assetPath!,
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        cacheWidth: 120,
        errorBuilder: (_, _, _) =>
            const Icon(Icons.photo_outlined, color: Colors.white70, size: 15),
      );
    }
    return Image.file(
      File(reference.filePath),
      width: double.infinity,
      height: double.infinity,
      fit: BoxFit.cover,
      cacheWidth: 120,
      errorBuilder: (_, _, _) => reference.isAsset
          ? Image.asset(
              reference.assetPath!,
              width: double.infinity,
              height: double.infinity,
              fit: BoxFit.cover,
            )
          : const Icon(Icons.photo_outlined, color: Colors.white70, size: 15),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('camera_active_guide_pill'),
      height: 42,
      padding: const EdgeInsets.fromLTRB(5, 5, 4, 5),
      decoration: BoxDecoration(
        color: const Color(0x7828282C),
        borderRadius: BorderRadius.circular(AppTheme.radiusFull),
        border: Border.all(
          color: isLocked
              ? AppColors.sunbeam.withValues(alpha: 0.45)
              : Colors.white.withValues(alpha: 0.12),
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Tooltip(
            message: 'Switch guide photo',
            child: GestureDetector(
              onTap: onOpenGallery,
              child: ClipOval(
                child: SizedBox(
                  width: 30,
                  height: 30,
                  child: _buildThumbnail(),
                ),
              ),
            ),
          ),
          if (isLocked) ...[
            const SizedBox(width: 4),
            Tooltip(
              message: 'Position locked • Tap to unlock',
              child: GestureDetector(
                onTap: onToggleLock,
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 3),
                  child: Icon(
                    Icons.lock_rounded,
                    size: 14,
                    color: AppColors.sunbeam,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(width: 2),
          Semantics(
            button: true,
            label: 'Remove reference guide',
            child: Tooltip(
              message: 'Remove reference',
              child: Material(
                type: MaterialType.transparency,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  key: const Key('camera_remove_guide_pill_button'),
                  customBorder: const CircleBorder(),
                  canRequestFocus: false,
                  focusColor: Colors.transparent,
                  hoverColor: Colors.transparent,
                  highlightColor: Colors.transparent,
                  splashColor: Colors.white.withValues(alpha: 0.22),
                  onTap: onClear,
                  child: Container(
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: Colors.white.withValues(alpha: 0.92),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CompactLabeledToolButton extends StatelessWidget {
  const _CompactLabeledToolButton({
    super.key,
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.isSelected,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String tooltip;
  final bool isSelected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = isSelected
        ? accent
        : Colors.white.withValues(alpha: 0.90);
    return Semantics(
      button: true,
      toggled: isSelected,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: Material(
          type: MaterialType.transparency,
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            canRequestFocus: false,
            focusColor: Colors.transparent,
            hoverColor: Colors.transparent,
            highlightColor: Colors.transparent,
            splashColor: accent.withValues(alpha: 0.16),
            onTap: onTap,
            child: SizedBox(
              height: 46,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 20, color: foreground),
                  const SizedBox(height: 3),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Text(
                          label,
                          maxLines: 1,
                          softWrap: false,
                          style: TextStyle(
                            color: isSelected
                                ? accent
                                : Colors.white.withValues(alpha: 0.80),
                            fontSize: 10.5,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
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
    );
  }
}

class _FlatSheetAction extends StatelessWidget {
  const _FlatSheetAction({
    required this.label,
    required this.isSelected,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        canRequestFocus: false,
        focusColor: Colors.transparent,
        hoverColor: Colors.transparent,
        highlightColor: Colors.transparent,
        splashColor: accent.withValues(alpha: 0.16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
          child: Center(
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                color: isSelected ? accent : Colors.white,
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                fontFeatures: AppTypography.tabularFigures,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Three horizontal lines where the top line is half-width, paired with the
/// combined studio menu.
class _RatioMenuIconPainter extends CustomPainter {
  const _RatioMenuIconPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round;

    final midY = size.height / 2;
    canvas.drawLine(
      const Offset(0, 1.5),
      Offset(size.width * 0.50, 1.5),
      paint,
    );
    canvas.drawLine(Offset(0, midY), Offset(size.width, midY), paint);
    canvas.drawLine(
      Offset(0, size.height - 1.5),
      Offset(size.width, size.height - 1.5),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _RatioMenuIconPainter oldDelegate) =>
      oldDelegate.color != color;
}

String? _resolveRecentPreviewPath(
  CameraState cameraState,
  List<RecreationPair> recentShots,
) {
  final candidates = <String?>[
    cameraState.recentGalleryPath,
    cameraState.lastCapturedPath,
    for (final shot in recentShots) ...[
      shot.recreationImagePath,
      shot.referenceImagePath,
    ],
  ];

  for (final path in candidates) {
    if (path == null || path.isEmpty) continue;
    if (path.startsWith('assets/') || File(path).existsSync()) {
      return path;
    }
  }
  return null;
}

/// Frosted bottom "toss away" target that morphs in smoothly while dragging
/// the reference guide, allowing quick removal when dropped onto it.
class _DragRemoveDropTarget extends StatelessWidget {
  const _DragRemoveDropTarget({required this.visible, required this.isHovered});

  final bool visible;
  final bool isHovered;

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.resolveDuration(context, AppMotion.state);
    final accent = AppColors.coralVibrant;

    return AnimatedOpacity(
      opacity: visible ? 1.0 : 0.0,
      duration: duration,
      curve: AppMotion.easeOutExpo,
      child: AnimatedScale(
        scale: !visible ? 0.85 : (isHovered ? 1.08 : 1.0),
        duration: duration,
        curve: AppMotion.easeOutExpo,
        child: AnimatedContainer(
          key: const Key('camera_drag_remove_target'),
          duration: duration,
          curve: AppMotion.easeOutExpo,
          height: 40,
          padding: const EdgeInsets.fromLTRB(7, 5, 14, 5),
          decoration: BoxDecoration(
            color: isHovered
                ? accent.withValues(alpha: 0.28)
                : const Color(0x94222226),
            borderRadius: BorderRadius.circular(AppTheme.radiusFull),
            border: Border.all(
              color: isHovered
                  ? accent.withValues(alpha: 0.90)
                  : Colors.white.withValues(alpha: 0.16),
              width: isHovered ? 1.2 : 0.8,
            ),
            boxShadow: [
              if (isHovered)
                BoxShadow(
                  color: accent.withValues(alpha: 0.30),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: duration,
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isHovered
                      ? accent
                      : Colors.white.withValues(alpha: 0.14),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.close_rounded,
                  size: 16,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                isHovered ? 'Release to remove' : 'Drop here to remove',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: isHovered ? 1.0 : 0.88),
                  fontSize: 12.5,
                  fontWeight: isHovered ? FontWeight.w700 : FontWeight.w600,
                  letterSpacing: -0.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
