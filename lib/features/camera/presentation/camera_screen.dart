import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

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
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';
import 'package:shotti_app/features/camera/presentation/widgets/camera_mode_bar.dart';
import 'package:shotti_app/features/camera/presentation/widgets/camera_soft_icons.dart';
import 'package:shotti_app/features/camera/presentation/widgets/camera_viewfinder.dart';
import 'package:shotti_app/features/camera/presentation/widgets/focus_exposure_reticle.dart';
import 'package:shotti_app/features/camera/presentation/widgets/ghost_opacity_dock.dart';
import 'package:shotti_app/features/camera/presentation/widgets/ghost_overlay_layer.dart';
import 'package:shotti_app/features/camera/presentation/widgets/in_camera_reference_tray.dart';
import 'package:shotti_app/features/camera/presentation/widgets/reference_shutter_deck.dart';
import 'package:shotti_app/features/camera/presentation/widgets/viewfinder_grid_overlay.dart';
import 'package:shotti_app/features/pose_guidance/presentation/pose_guidance_controller.dart';
import 'package:shotti_app/features/review/domain/photo_filter.dart';

enum _ViewfinderDragMode { none, zoom, brightness }

/// Fixed width of the slim landscape control rail beside the viewfinder.
const double _kLandscapeRailWidth = 104.0;

/// Decluttered, purpose-built Reference Camera viewfinder:
/// - Top optical bar (5 controls: Back, Ratio, Flash, Tools, Switch Lens)
/// - Collapsible Optical Tools panel (`Timer`, `Grid`, `Level`)
/// - Adaptive rounded viewfinder with compact Guide Controls (`Lock` + `⋯`),
///   single `Zoom` pill, transient status feedback, and bottom guide controls
///   (`GhostOpacityDock` + `CameraModeBar` only when a reference is active)
/// - Bottom `ReferenceShutterDeck` (`Reference Slot` · `Shutter` · `Last Take`)
class CameraScreen extends ConsumerStatefulWidget {
  const CameraScreen({super.key});

  @override
  ConsumerState<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends ConsumerState<CameraScreen>
    with WidgetsBindingObserver {
  late CameraViewMode _viewMode;
  bool _showShutterBlink = false;
  bool _isProcessingCapture = false;
  bool _isPeekingLive = false;
  bool _showToolsPanel = false;
  bool _isGuideMoreExpanded = false;

  bool _showStatusPill = false;
  String? _statusMessage;
  Timer? _statusTimer;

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
  double _lensFlipTurns = 0.0;
  double? _lastViewfinderAspectRatio;

  CameraViewMode _viewModeFromOverlay(OverlayDisplayMode mode) =>
      switch (mode) {
        OverlayDisplayMode.ghost => CameraViewMode.ghost,
        OverlayDisplayMode.outline => CameraViewMode.outline,
        OverlayDisplayMode.split => CameraViewMode.split,
      };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    final initialState = ref.read(cameraControllerProvider);
    _viewMode = initialState.hasReference
        ? _viewModeFromOverlay(initialState.overlayTransform.displayMode)
        : CameraViewMode.ghost;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(cameraControllerProvider.notifier).initialize();
    });
  }

  @override
  void dispose() {
    _statusTimer?.cancel();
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

  void _onModeRailChanged(CameraViewMode nextMode, CameraNotifier notifier) {
    setState(() => _viewMode = nextMode);

    switch (nextMode) {
      case CameraViewMode.ghost:
        notifier.setDisplayMode(OverlayDisplayMode.ghost);
      case CameraViewMode.outline:
        notifier.setDisplayMode(OverlayDisplayMode.outline);
      case CameraViewMode.split:
        notifier.setDisplayMode(OverlayDisplayMode.split);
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

  void _triggerStatusPill(String message) {
    _statusTimer?.cancel();
    if (!mounted) return;
    setState(() {
      _statusMessage = message;
      _showStatusPill = true;
    });
    _statusTimer = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) {
        setState(() => _showStatusPill = false);
      }
    });
  }

  void _dismissStatusPill() {
    _statusTimer?.cancel();
    if (mounted && _showStatusPill) {
      setState(() => _showStatusPill = false);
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
    if (_isProcessingCapture) return;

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
    if (_isProcessingCapture) return;
    final notifier = ref.read(cameraControllerProvider.notifier);

    if (mounted) {
      setState(() => _isProcessingCapture = true);
    }
    if (mounted && !AppMotion.reduceMotion(context)) {
      setState(() => _showShutterBlink = true);
      Future<void>.delayed(const Duration(milliseconds: 110), () {
        if (mounted) setState(() => _showShutterBlink = false);
      });
    }

    try {
      final cameraState = ref.read(cameraControllerProvider);
      final bool isLandscape =
          MediaQuery.orientationOf(context) == Orientation.landscape;
      final double? targetRatio =
          _lastViewfinderAspectRatio ??
          cameraState.resolvedAspectRatio(isLandscape: isLandscape);
      final capturedPath = await notifier.takePicture(
        targetAspectRatio: targetRatio,
      );
      if (capturedPath != null && mounted) {
        context.push(
          '/review',
          extra: <String, Object?>{
            'path': capturedPath,
            'filter': PhotoFilterPreset.original,
            'frameAspectRatio': ?targetRatio,
          },
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessingCapture = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<CameraState>(cameraControllerProvider, (prev, next) {
      final hadRef = prev?.hasReference ?? false;
      final prevId = prev?.referenceImage?.id;
      final nextId = next.referenceImage?.id;
      if (next.hasReference && (!hadRef || prevId != nextId)) {
        final mode = _viewModeFromOverlay(next.overlayTransform.displayMode);
        if (_viewMode != mode) {
          setState(() => _viewMode = mode);
        }
      } else if (hadRef && !next.hasReference) {
        if (_isDraggingGuide || _isPeekingLive || _isGuideMoreExpanded) {
          setState(() {
            _isDraggingGuide = false;
            _isPeekingLive = false;
            _isGuideMoreExpanded = false;
          });
        }
        _dismissStatusPill();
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

    final showLiveOverlays =
        cameraState.isInitialized &&
        !cameraState.isLoading &&
        cameraState.errorMessage == null;

    final isLocked = cameraState.overlayTransform.isLocked;
    final isFlipped = cameraState.overlayTransform.isFlippedHorizontally;
    final showGuideOverlay = cameraState.hasReference;
    final isGuideGesturesActive =
        showGuideOverlay && !isLocked && !_isPeekingLive;

    final hasActiveOpticalTool =
        cameraState.timerSeconds > 0 || cameraState.isGridEnabled;

    final mediaPadding = MediaQuery.paddingOf(context);
    final headerReservedHeight = mediaPadding.top + 56.0;
    final bool isLandscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;

    return Theme(
      data: AppTheme.cameraDarkTheme.copyWith(
        splashColor: Colors.white.withValues(alpha: 0.14),
        highlightColor: Colors.transparent,
        hoverColor: Colors.transparent,
        focusColor: Colors.transparent,
      ),
      child: PopScope(
        canPop: !_showToolsPanel && !_isGuideMoreExpanded,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) {
            notifier.clearReference();
          } else if (_showToolsPanel || _isGuideMoreExpanded) {
            setState(() {
              _showToolsPanel = false;
              _isGuideMoreExpanded = false;
            });
          }
        },
        child: Scaffold(
          backgroundColor: AppColors.darkroomCanvas,
          body: Stack(
            fit: StackFit.expand,
            children: [
              Flex(
                direction: isLandscape ? Axis.horizontal : Axis.vertical,
                crossAxisAlignment: isLandscape
                    ? CrossAxisAlignment.stretch
                    : CrossAxisAlignment.center,
                children: [
                  if (!isLandscape) SizedBox(height: headerReservedHeight),

                  // Center: Adaptive Rounded Viewfinder
                  Expanded(
                    child: Padding(
                      padding: isLandscape
                          ? EdgeInsets.fromLTRB(
                              mediaPadding.left + 6,
                              mediaPadding.top + 6,
                              4,
                              mediaPadding.bottom + 6,
                            )
                          : const EdgeInsets.symmetric(horizontal: 4),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final maxW = constraints.maxWidth;
                          final maxH = constraints.maxHeight;
                          final geometry = ViewfinderFrameGeometry.resolve(
                            availableSize: Size(maxW, maxH),
                            aspectRatio: cameraState.aspectRatio,
                            referenceAspectRatio:
                                cameraState.referenceImage?.aspectRatio,
                            isLandscape: isLandscape,
                          );
                          final frameW = geometry.frameSize.width;
                          final frameH = geometry.frameSize.height;

                          final hPad = ((maxW - frameW) / 2).clamp(0.0, maxW);
                          final vMargin = (maxH - frameH).clamp(0.0, maxH);
                          final topPad = vMargin / 2;
                          final bottomPad = topPad;
                          final duration = AppMotion.resolveDuration(
                            context,
                            AppMotion.transition,
                          );
                          final activeSize = Size(frameW, frameH);
                          final activeRect = Offset.zero & activeSize;
                          if (frameW > 0 && frameH > 0) {
                            _lastViewfinderAspectRatio =
                                geometry.frameAspectRatio;
                          }

                          return Stack(
                            fit: StackFit.expand,
                            children: [
                              AnimatedPositioned(
                                key: const Key('camera_viewfinder_frame'),
                                duration: duration,
                                curve: AppMotion.easeOutExpo,
                                left: hPad,
                                right: hPad,
                                top: topPad,
                                bottom: bottomPad,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(
                                    isLandscape ? 24 : 28,
                                  ),
                                  child: Container(
                                    color: Colors.black,
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        // 1. Live Hardware Viewfinder (color-accurate)
                                        CameraViewfinder(
                                          controller: cameraService.controller,
                                          isInitialized:
                                              cameraState.isInitialized,
                                          isLoading: cameraState.isLoading,
                                          errorMessage:
                                              cameraState.errorMessage,
                                          onRetry: notifier.initialize,
                                        ),

                                        // 1.5 Camera Gestures (Tap-to-focus, Pinch-to-zoom, Brightness)
                                        // Active only when guide is absent, Off, Locked, or Peeking Live.
                                        if (showLiveOverlays &&
                                            !isGuideGesturesActive)
                                          GestureDetector(
                                            key: const Key(
                                              'camera_viewfinder_gestures',
                                            ),
                                            behavior:
                                                HitTestBehavior.translucent,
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
                                                  notifier
                                                      .cancelZoomAnimation();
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
                                                  () => _isDraggingExposure =
                                                      false,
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

                                        // 2. Ghost / Outline / Split Overlay Layer
                                        if (showGuideOverlay)
                                          GhostOverlayLayer(
                                            key: ValueKey(
                                              cameraState.referenceImage!.id,
                                            ),
                                            reference:
                                                cameraState.referenceImage!,
                                            transform:
                                                cameraState.overlayTransform,
                                            coverFill:
                                                cameraState.aspectRatio ==
                                                CameraAspectRatio.matchRef,
                                            comparisonResult:
                                                poseState.comparisonResult,
                                            isPeekingLive: _isPeekingLive,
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
                                                });
                                              }
                                            },
                                          ),

                                        // 3. Composition Grid overlay
                                        if (showLiveOverlays &&
                                            cameraState.isGridEnabled)
                                          const IgnorePointer(
                                            child: ViewfinderGridOverlay(),
                                          ),

                                        // 4. Tap-to-Focus reticle + brightness slider + top lock
                                        if (showLiveOverlays &&
                                            _focusPoint != null)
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
                                              await notifier
                                                  .toggleExposureLock();
                                              _scheduleFocusReticleFade();
                                            },
                                          ),

                                        // Tap-outside scrim to close the expanded vertical guide menu
                                        if (cameraState.hasReference &&
                                            _isGuideMoreExpanded)
                                          Positioned.fill(
                                            child: GestureDetector(
                                              behavior:
                                                  HitTestBehavior.translucent,
                                              onTap: () => setState(
                                                () => _isGuideMoreExpanded =
                                                    false,
                                              ),
                                            ),
                                          ),

                                        // Top-left Sleek Vertical Expanding Guide Menu (`v` -> Mirror / Match frame / Reset / Clear)
                                        if (cameraState.hasReference)
                                          Positioned(
                                            top: 10,
                                            left: 10,
                                            child: _VerticalGuideControls(
                                              isFlipped: isFlipped,
                                              isMatchRatio:
                                                  cameraState.aspectRatio ==
                                                  CameraAspectRatio.matchRef,
                                              isExpanded: _isGuideMoreExpanded,
                                              onToggleExpanded: () {
                                                HapticFeedback.selectionClick();
                                                setState(
                                                  () => _isGuideMoreExpanded =
                                                      !_isGuideMoreExpanded,
                                                );
                                              },
                                              onToggleFlip: () {
                                                HapticFeedback.selectionClick();
                                                notifier.toggleHorizontalFlip();
                                              },
                                              onMatchRatio: () {
                                                HapticFeedback.selectionClick();
                                                notifier
                                                    .matchReferenceAspectRatio();
                                              },
                                              onReset: () {
                                                HapticFeedback.selectionClick();
                                                notifier.resetGeometry();
                                                _triggerStatusPill(
                                                  'Guide reset',
                                                );
                                              },
                                              onClear: () {
                                                HapticFeedback.selectionClick();
                                                setState(
                                                  () => _isGuideMoreExpanded =
                                                      false,
                                                );
                                                notifier.clearReference();
                                                _dismissStatusPill();
                                              },
                                            ),
                                          ),

                                        // Minimal 1-line transient status pill (Lock / Reset only)
                                        if (_statusMessage != null)
                                          Positioned(
                                            top: cameraState.hasReference
                                                ? 58
                                                : 14,
                                            left: 56,
                                            right: 56,
                                            child: IgnorePointer(
                                              child: Align(
                                                alignment: Alignment.topCenter,
                                                child: AnimatedOpacity(
                                                  opacity: _showStatusPill
                                                      ? 1.0
                                                      : 0.0,
                                                  duration:
                                                      AppMotion.resolveDuration(
                                                        context,
                                                        AppMotion.state,
                                                      ),
                                                  curve: AppMotion.easeOutExpo,
                                                  child: _MinimalStatusPill(
                                                    message: _statusMessage!,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),

                                        // Top-right Zoom pill + Lock button (when reference active)
                                        Positioned(
                                          top: 10,
                                          right: 10,
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              _ViewfinderZoomCycleButton(
                                                zoomListenable:
                                                    notifier.liveZoomNotifier,
                                                onTap: () => _cycleZoomPreset(
                                                  cameraState,
                                                  notifier,
                                                ),
                                              ),
                                              if (cameraState.hasReference) ...[
                                                const SizedBox(height: 10),
                                                _ViewfinderLockButton(
                                                  key: const Key(
                                                    'camera_lock_button',
                                                  ),
                                                  isLocked: isLocked,
                                                  onTap: () {
                                                    HapticFeedback.selectionClick();
                                                    notifier.toggleLock();
                                                    final willBeLocked =
                                                        !isLocked;
                                                    _triggerStatusPill(
                                                      willBeLocked
                                                          ? 'Guide locked · Tap to focus'
                                                          : 'Guide unlocked · Drag to fit',
                                                    );
                                                  },
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),

                                        // Quiet "+ Reference" prompt when no guide is active
                                        if (!cameraState.hasReference &&
                                            showLiveOverlays)
                                          Positioned(
                                            left: 0,
                                            right: 0,
                                            bottom: 18,
                                            child: Center(
                                              child: Semantics(
                                                button: true,
                                                label: 'Add reference to guide',
                                                child: SpringPressable(
                                                  key: const Key(
                                                    'camera_add_reference_pill',
                                                  ),
                                                  pressedScale: 0.95,
                                                  onTap: () =>
                                                      InCameraReferenceTray.show(
                                                        context,
                                                      ),
                                                  child: Padding(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          vertical: 4,
                                                        ),
                                                    child: ClipRRect(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            999,
                                                          ),
                                                      child: BackdropFilter(
                                                        filter:
                                                            ui.ImageFilter.blur(
                                                              sigmaX: 16,
                                                              sigmaY: 16,
                                                            ),
                                                        child: Container(
                                                          constraints:
                                                              const BoxConstraints(
                                                                minHeight: 40,
                                                              ),
                                                          padding:
                                                              const EdgeInsets.symmetric(
                                                                horizontal: 15,
                                                                vertical: 9,
                                                              ),
                                                          decoration: BoxDecoration(
                                                            color: AppColors
                                                                .darkroomScrim,
                                                            borderRadius:
                                                                BorderRadius.circular(
                                                                  999,
                                                                ),
                                                          ),
                                                          child: const Row(
                                                            mainAxisSize:
                                                                MainAxisSize
                                                                    .min,
                                                            children: [
                                                              CameraSoftIcon(
                                                                type: CameraSoftIconType
                                                                    .guideStack,
                                                                color: Colors
                                                                    .white,
                                                                size: 16,
                                                              ),
                                                              SizedBox(
                                                                width: 7,
                                                              ),
                                                              Text(
                                                                'Add reference',
                                                                style: TextStyle(
                                                                  color: Colors
                                                                      .white,
                                                                  fontSize:
                                                                      12.5,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w600,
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
                                            ),
                                          ),

                                        // Guide Opacity Dock + Hold-to-Peek-Live in Ghost & Outline modes
                                        if (showGuideOverlay &&
                                            (_viewMode ==
                                                    CameraViewMode.ghost ||
                                                _viewMode ==
                                                    CameraViewMode.outline ||
                                                _viewMode ==
                                                    CameraViewMode.split))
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
                                                  isPeekingLive: _isPeekingLive,
                                                  onPeekLiveChanged: (peeking) {
                                                    if (_isPeekingLive !=
                                                        peeking) {
                                                      setState(
                                                        () => _isPeekingLive =
                                                            peeking,
                                                      );
                                                    }
                                                  },
                                                  onOpacityChanged:
                                                      notifier.setOpacity,
                                                ),
                                              ),
                                            ),
                                          ),

                                        // Centered Guide Mode Rail (Ghost · Outline · Split) — Active Reference Only
                                        if (cameraState.hasReference)
                                          Positioned(
                                            left: 0,
                                            right: 0,
                                            bottom: 6,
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
                                                  child: CameraModeBar(
                                                    activeMode: _viewMode,
                                                    onModeChanged: (mode) =>
                                                        _onModeRailChanged(
                                                          mode,
                                                          notifier,
                                                        ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),

                                        // Timer Countdown Overlay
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
                                                        .withValues(
                                                          alpha: 0.65,
                                                        ),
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
                                                      fontWeight:
                                                          FontWeight.w600,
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
                                            child: Container(
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),

                                        // Visible hand-off while the capture is
                                        // cropped/saved and review is prepared.
                                        if (_isProcessingCapture &&
                                            !_showShutterBlink)
                                          Positioned.fill(
                                            key: const Key(
                                              'camera_processing_overlay',
                                            ),
                                            child: IgnorePointer(
                                              child: ColoredBox(
                                                color: Colors.black.withValues(
                                                  alpha: 0.38,
                                                ),
                                                child: Center(
                                                  child: Semantics(
                                                    liveRegion: true,
                                                    excludeSemantics: true,
                                                    label: 'Processing shot',
                                                    child: Container(
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                            horizontal: 18,
                                                            vertical: 12,
                                                          ),
                                                      decoration: BoxDecoration(
                                                        color: AppColors
                                                            .obsidian
                                                            .withValues(
                                                              alpha: 0.84,
                                                            ),
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              AppTheme
                                                                  .radiusFull,
                                                            ),
                                                        border: Border.all(
                                                          color: Colors.white
                                                              .withValues(
                                                                alpha: 0.18,
                                                              ),
                                                        ),
                                                      ),
                                                      child: const Row(
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        children: [
                                                          SizedBox(
                                                            width: 18,
                                                            height: 18,
                                                            child: CircularProgressIndicator(
                                                              strokeWidth: 2,
                                                              valueColor:
                                                                  AlwaysStoppedAnimation<
                                                                    Color
                                                                  >(
                                                                    Colors
                                                                        .white,
                                                                  ),
                                                            ),
                                                          ),
                                                          SizedBox(width: 12),
                                                          Text(
                                                            'Processing shot…',
                                                            style: TextStyle(
                                                              color:
                                                                  Colors.white,
                                                              fontSize: 13.5,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w600,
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

                  if (isLandscape)
                    Padding(
                      padding: EdgeInsets.only(right: mediaPadding.right),
                      child: SizedBox(
                        width: _kLandscapeRailWidth,
                        child: Padding(
                          padding: EdgeInsets.only(
                            top: mediaPadding.top + 2,
                            bottom: mediaPadding.bottom + 2,
                          ),
                          child: Column(
                            key: const Key('camera_landscape_rail'),
                            children: [
                              _BareOpticalIconButton(
                                key: const Key('camera_back_button'),
                                iconType: CameraSoftIconType.back,
                                iconSize: 24,
                                semanticLabel: 'Go back',
                                tooltip: 'Back',
                                onTap: () {
                                  _cancelCountdown();
                                  _dismissStatusPill();
                                  notifier.clearReference();
                                  if (context.canPop()) {
                                    context.pop();
                                  } else {
                                    context.go('/studio');
                                  }
                                },
                              ),
                              _RatioInstrumentPill(
                                key: const Key('camera_ratio_button'),
                                label: cameraState.aspectRatio.label,
                                isHighlighted:
                                    cameraState.aspectRatio !=
                                    CameraAspectRatio.full,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  notifier.cycleAspectRatio();
                                },
                              ),
                              _BareOpticalIconButton(
                                key: const Key('camera_flash_button'),
                                iconType: cameraState.isFlashOn
                                    ? CameraSoftIconType.flashOn
                                    : CameraSoftIconType.flashOff,
                                iconSize: 20,
                                iconColor: cameraState.isFlashOn
                                    ? AppColors.darkroomGold
                                    : Colors.white,
                                isActive: cameraState.isFlashOn,
                                showActiveDot: cameraState.isFlashOn,
                                activeDotColor: AppColors.darkroomGold,
                                semanticLabel: 'Toggle camera flash',
                                tooltip: cameraState.isFlashOn
                                    ? 'Flash on'
                                    : 'Flash off',
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  notifier.toggleFlash();
                                },
                              ),
                              _ToolsInstrumentButton(
                                key: const Key('camera_tools_button'),
                                isOpen: _showToolsPanel,
                                timerSeconds: cameraState.timerSeconds,
                                hasActiveTools: hasActiveOpticalTool,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(
                                    () => _showToolsPanel = !_showToolsPanel,
                                  );
                                },
                              ),
                              const Spacer(),
                              ReferenceShutterDeck(
                                reference: cameraState.referenceImage,
                                isInitialized: cameraState.isInitialized,
                                isCapturing: cameraState.isCapturing,
                                countdownRemaining: _countdownRemaining,
                                hasActiveGuide: showGuideOverlay,
                                lensFlipTurns: _lensFlipTurns,
                                compact: true,
                                onOpenReferenceTray: () =>
                                    InCameraReferenceTray.show(context),
                                onCapturePressed: _onShutterPressed,
                                onSwitchCamera: () {
                                  HapticFeedback.selectionClick();
                                  setState(() => _lensFlipTurns += 0.5);
                                  notifier.switchCamera();
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else
                    // Bottom Purpose-Built Reference Shutter Deck
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(0, 10, 0, 8),
                        child: ReferenceShutterDeck(
                          reference: cameraState.referenceImage,
                          isInitialized: cameraState.isInitialized,
                          isCapturing: cameraState.isCapturing,
                          countdownRemaining: _countdownRemaining,
                          hasActiveGuide: showGuideOverlay,
                          lensFlipTurns: _lensFlipTurns,
                          onOpenReferenceTray: () =>
                              InCameraReferenceTray.show(context),
                          onCapturePressed: _onShutterPressed,
                          onSwitchCamera: () {
                            HapticFeedback.selectionClick();
                            setState(() => _lensFlipTurns += 0.5);
                            notifier.switchCamera();
                          },
                        ),
                      ),
                    ),
                ],
              ),

              // Scrim to dismiss optical tools panel when tapping outside
              if (_showToolsPanel)
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: () => setState(() => _showToolsPanel = false),
                  ),
                ),

              // Collapsible Floating Optical Tools Panel (Timer · Grid)
              if (_showToolsPanel)
                Positioned(
                  top: isLandscape
                      ? mediaPadding.top + 142
                      : headerReservedHeight + 4,
                  right: isLandscape
                      ? mediaPadding.right + _kLandscapeRailWidth + 8
                      : 12,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: BackdropFilter(
                      filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                      child: Container(
                        key: const Key('camera_tools_panel'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.darkroomScrim,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _TimerInstrumentButton(
                              key: const Key('camera_timer_button'),
                              timerSeconds: cameraState.timerSeconds,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                notifier.cycleTimer();
                              },
                            ),
                            const SizedBox(width: 4),
                            _GridInstrumentButton(
                              key: const Key('camera_grid_button'),
                              isActive: cameraState.isGridEnabled,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                notifier.toggleGrid();
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

              // Top Optical Instrument Bar (portrait only; landscape moves these
              // controls into the slim right rail).
              if (!isLandscape)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
                      child: Row(
                        children: [
                          _BareOpticalIconButton(
                            key: const Key('camera_back_button'),
                            iconType: CameraSoftIconType.back,
                            iconSize: 24,
                            semanticLabel: 'Go back',
                            tooltip: 'Back',
                            onTap: () {
                              _cancelCountdown();
                              _dismissStatusPill();
                              notifier.clearReference();
                              if (context.canPop()) {
                                context.pop();
                              } else {
                                context.go('/studio');
                              }
                            },
                          ),
                          const Spacer(),
                          _RatioInstrumentPill(
                            key: const Key('camera_ratio_button'),
                            label: cameraState.aspectRatio.label,
                            isHighlighted:
                                cameraState.aspectRatio !=
                                CameraAspectRatio.full,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              notifier.cycleAspectRatio();
                            },
                          ),
                          const SizedBox(width: 4),
                          _BareOpticalIconButton(
                            key: const Key('camera_flash_button'),
                            iconType: cameraState.isFlashOn
                                ? CameraSoftIconType.flashOn
                                : CameraSoftIconType.flashOff,
                            iconSize: 20,
                            iconColor: cameraState.isFlashOn
                                ? AppColors.darkroomGold
                                : Colors.white,
                            isActive: cameraState.isFlashOn,
                            showActiveDot: cameraState.isFlashOn,
                            activeDotColor: AppColors.darkroomGold,
                            semanticLabel: 'Toggle camera flash',
                            tooltip: cameraState.isFlashOn
                                ? 'Flash on'
                                : 'Flash off',
                            onTap: () {
                              HapticFeedback.selectionClick();
                              notifier.toggleFlash();
                            },
                          ),
                          const SizedBox(width: 4),
                          _ToolsInstrumentButton(
                            key: const Key('camera_tools_button'),
                            isOpen: _showToolsPanel,
                            timerSeconds: cameraState.timerSeconds,
                            hasActiveTools: hasActiveOpticalTool,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(
                                () => _showToolsPanel = !_showToolsPanel,
                              );
                            },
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
    );
  }
}

class _MinimalStatusPill extends StatelessWidget {
  const _MinimalStatusPill({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.darkroomScrim,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            message,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

/// Top-left guide controls: an instant `40x40` Clear (`X`) circle above
/// a matching down-chevron trigger (`48x48` thumb targets) that reveals
/// spaced floating action circles (`Mirror`, `Match frame`, `Reset`).
class _VerticalGuideControls extends StatelessWidget {
  const _VerticalGuideControls({
    required this.isFlipped,
    required this.isMatchRatio,
    required this.isExpanded,
    required this.onToggleExpanded,
    required this.onToggleFlip,
    required this.onMatchRatio,
    required this.onReset,
    required this.onClear,
  });

  final bool isFlipped;
  final bool isMatchRatio;
  final bool isExpanded;
  final VoidCallback onToggleExpanded;
  final VoidCallback onToggleFlip;
  final VoidCallback onMatchRatio;
  final VoidCallback onReset;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.resolveDuration(
      context,
      const Duration(milliseconds: 240),
    );
    return Column(
      key: const Key('camera_guide_strip'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          button: true,
          label: 'Remove reference guide',
          child: SpringPressable(
            key: const Key('camera_remove_guide_pill_button'),
            pressedScale: 0.90,
            onTap: onClear,
            child: SizedBox(
              width: 48,
              height: 48,
              child: Center(
                child: ClipOval(
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.darkroomScrim,
                      ),
                      alignment: Alignment.center,
                      child: const CameraSoftIcon(
                        type: CameraSoftIconType.close,
                        size: 17,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Semantics(
          button: true,
          toggled: isExpanded,
          label: isExpanded ? 'Collapse guide tools' : 'Expand guide tools',
          child: SpringPressable(
            key: const Key('camera_guide_more_button'),
            pressedScale: 0.90,
            onTap: onToggleExpanded,
            child: SizedBox(
              width: 48,
              height: 48,
              child: Center(
                child: ClipOval(
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                    child: AnimatedContainer(
                      duration: duration,
                      curve: AppMotion.easeOutExpo,
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.darkroomScrim,
                      ),
                      alignment: Alignment.center,
                      child: AnimatedRotation(
                        turns: isExpanded ? 0.5 : 0.0,
                        duration: duration,
                        curve: AppMotion.easeOutExpo,
                        child: const CameraSoftIcon(
                          type: CameraSoftIconType.chevronDown,
                          size: 17,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: duration,
          curve: AppMotion.easeOutExpo,
          alignment: Alignment.topLeft,
          child: AnimatedOpacity(
            duration: duration,
            curve: AppMotion.easeOutExpo,
            opacity: isExpanded ? 1.0 : 0.0,
            child: isExpanded
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 8),
                      _GuideMenuRow(
                        key: const Key('camera_flip_guide_button'),
                        iconType: CameraSoftIconType.mirror,
                        label: 'Mirror',
                        tooltip: 'Mirror guide',
                        isSelected: isFlipped,
                        onTap: onToggleFlip,
                      ),
                      const SizedBox(height: 8),
                      _GuideMenuRow(
                        key: const Key('camera_match_ratio_button'),
                        iconType: CameraSoftIconType.matchFrame,
                        label: 'Match frame',
                        tooltip: 'Match reference aspect ratio',
                        isSelected: isMatchRatio,
                        onTap: onMatchRatio,
                      ),
                      const SizedBox(height: 8),
                      _GuideMenuRow(
                        key: const Key('camera_reset_button'),
                        iconType: CameraSoftIconType.reset,
                        label: 'Reset',
                        tooltip: 'Reset guide geometry',
                        onTap: onReset,
                      ),
                    ],
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }
}

class _GuideMenuRow extends StatelessWidget {
  const _GuideMenuRow({
    super.key,
    required this.iconType,
    required this.label,
    required this.tooltip,
    required this.onTap,
    this.isSelected = false,
  });

  final CameraSoftIconType iconType;
  final String label;
  final String tooltip;
  final VoidCallback onTap;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.resolveDuration(context, AppMotion.state);
    return Semantics(
      button: true,
      toggled: isSelected,
      label: tooltip,
      child: SpringPressable(
        pressedScale: 0.92,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.only(right: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 48,
                height: 48,
                child: Center(
                  child: ClipOval(
                    child: BackdropFilter(
                      filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                      child: AnimatedContainer(
                        duration: duration,
                        curve: AppMotion.easeOutExpo,
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isSelected
                              ? AppColors.darkroomPorcelain
                              : AppColors.darkroomScrim,
                        ),
                        alignment: Alignment.center,
                        child: CameraSoftIcon(
                          type: iconType,
                          size: 18,
                          strokeWidth: 1.85,
                          color: isSelected
                              ? AppColors.darkroomCanvas
                              : Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  color: isSelected
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.90),
                  fontSize: 11.5,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  letterSpacing: 0.1,
                  shadows: const [
                    Shadow(color: Colors.black87, blurRadius: 8),
                    Shadow(color: Colors.black54, blurRadius: 2),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ViewfinderLockButton extends StatelessWidget {
  const _ViewfinderLockButton({
    super.key,
    required this.isLocked,
    required this.onTap,
  });

  final bool isLocked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.resolveDuration(context, AppMotion.state);
    return Semantics(
      button: true,
      toggled: isLocked,
      label: isLocked ? 'Unlock guide' : 'Lock guide',
      child: SpringPressable(
        pressedScale: 0.90,
        onTap: onTap,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: ClipOval(
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                child: AnimatedContainer(
                  duration: duration,
                  curve: AppMotion.easeOutExpo,
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isLocked
                        ? AppColors.darkroomPorcelain
                        : AppColors.darkroomScrim,
                  ),
                  alignment: Alignment.center,
                  child: CameraSoftIcon(
                    type: isLocked
                        ? CameraSoftIconType.lock
                        : CameraSoftIconType.unlock,
                    size: isLocked ? 16 : 17,
                    color: isLocked ? AppColors.darkroomCanvas : Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ToolsInstrumentButton extends StatelessWidget {
  const _ToolsInstrumentButton({
    super.key,
    required this.isOpen,
    required this.timerSeconds,
    required this.hasActiveTools,
    required this.onTap,
  });

  final bool isOpen;
  final int timerSeconds;
  final bool hasActiveTools;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      toggled: isOpen,
      label: 'Optical tools: timer and grid',
      child: SpringPressable(
        pressedScale: 0.90,
        onTap: onTap,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Stack(
            alignment: Alignment.center,
            children: [
              AnimatedContainer(
                duration: AppMotion.resolveDuration(context, AppMotion.state),
                curve: AppMotion.easeOutExpo,
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isOpen
                      ? AppColors.darkroomPorcelain
                      : Colors.transparent,
                ),
                alignment: Alignment.center,
                child: CameraSoftIcon(
                  type: CameraSoftIconType.tools,
                  size: 20,
                  color: isOpen ? AppColors.darkroomCanvas : Colors.white,
                ),
              ),
              if (!isOpen && timerSeconds > 0)
                Positioned(
                  top: 5,
                  right: 3,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.darkroomPorcelain,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${timerSeconds}s',
                      style: AppTypography.monoTelemetry(
                        color: AppColors.darkroomCanvas,
                        fontSize: 9.0,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                )
              else if (!isOpen && hasActiveTools)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.darkroomPorcelain,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RatioInstrumentPill extends StatelessWidget {
  const _RatioInstrumentPill({
    super.key,
    required this.label,
    required this.isHighlighted,
    required this.onTap,
  });

  final String label;
  final bool isHighlighted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color fg = isHighlighted
        ? AppColors.darkroomCanvas
        : Colors.white.withValues(alpha: 0.78);
    return Semantics(
      button: true,
      label: 'Frame aspect ratio $label, tap to cycle',
      child: SpringPressable(
        pressedScale: 0.92,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          alignment: Alignment.center,
          child: AnimatedContainer(
            duration: AppMotion.resolveDuration(context, AppMotion.state),
            curve: AppMotion.easeOutExpo,
            constraints: const BoxConstraints(minWidth: 44, minHeight: 30),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              color: isHighlighted
                  ? AppColors.darkroomPorcelain
                  : Colors.transparent,
            ),
            alignment: Alignment.center,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: AppTypography.monoTelemetry(
                  color: fg,
                  fontSize: 12.0,
                  fontWeight: isHighlighted ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TimerInstrumentButton extends StatelessWidget {
  const _TimerInstrumentButton({
    super.key,
    required this.timerSeconds,
    required this.onTap,
  });

  final int timerSeconds;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isActive = timerSeconds > 0;
    return Semantics(
      button: true,
      label: isActive
          ? 'Self-timer $timerSeconds seconds, tap to cycle'
          : 'Self-timer off, tap to cycle',
      child: SpringPressable(
        pressedScale: 0.90,
        onTap: onTap,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: AnimatedContainer(
              duration: AppMotion.resolveDuration(context, AppMotion.state),
              curve: AppMotion.easeOutExpo,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              height: 36,
              padding: EdgeInsets.symmetric(horizontal: isActive ? 10 : 0),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                color: isActive
                    ? AppColors.darkroomPorcelain
                    : Colors.transparent,
              ),
              alignment: Alignment.center,
              child: isActive
                  ? FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '${timerSeconds}s',
                        maxLines: 1,
                        softWrap: false,
                        style: AppTypography.monoTelemetry(
                          color: AppColors.darkroomCanvas,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    )
                  : const CameraSoftIcon(
                      type: CameraSoftIconType.timer,
                      size: 20,
                      color: Colors.white,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GridInstrumentButton extends StatelessWidget {
  const _GridInstrumentButton({
    super.key,
    required this.isActive,
    required this.onTap,
  });

  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      toggled: isActive,
      label: 'Toggle composition grid',
      child: SpringPressable(
        pressedScale: 0.90,
        onTap: onTap,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: AnimatedContainer(
              duration: AppMotion.resolveDuration(context, AppMotion.state),
              curve: AppMotion.easeOutExpo,
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isActive
                    ? AppColors.darkroomPorcelain
                    : Colors.transparent,
              ),
              alignment: Alignment.center,
              child: CameraSoftIcon(
                type: CameraSoftIconType.grid,
                size: 20,
                color: isActive ? AppColors.darkroomCanvas : Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bare floating optical icon button with generous `48x48` hit target and
/// zero enclosing circles or borders.
class _BareOpticalIconButton extends StatelessWidget {
  const _BareOpticalIconButton({
    super.key,
    required this.iconType,
    required this.semanticLabel,
    required this.onTap,
    this.iconSize = 21,
    this.tooltip,
    this.isActive = false,
    this.iconColor = Colors.white,
    this.showActiveDot = false,
    this.activeDotColor = AppColors.darkroomPorcelain,
  });

  final CameraSoftIconType iconType;
  final double iconSize;
  final String semanticLabel;
  final VoidCallback onTap;
  final String? tooltip;
  final bool isActive;
  final Color iconColor;
  final bool showActiveDot;
  final Color activeDotColor;

  @override
  Widget build(BuildContext context) {
    final Widget iconWidget = CameraSoftIcon(
      type: iconType,
      size: iconSize,
      color: iconColor,
    );

    final child = Semantics(
      button: true,
      toggled: isActive,
      label: semanticLabel,
      child: SpringPressable(
        pressedScale: 0.90,
        onTap: onTap,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Stack(
            alignment: Alignment.center,
            children: [
              iconWidget,
              if (showActiveDot)
                Positioned(
                  bottom: 7,
                  child: Container(
                    width: 3.5,
                    height: 3.5,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: activeDotColor,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    return child;
  }
}

/// Borderless frosted circular zoom cycler (`1x` -> `2x` -> `4x` -> `1x`),
/// inverting cleanly to solid porcelain white when zoomed.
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
        final Color fg = isZoomed ? AppColors.darkroomCanvas : Colors.white;

        return Semantics(
          button: true,
          label: 'Zoom ${numberText}x, tap to cycle 1x, 2x, 4x',
          child: SpringPressable(
            key: const Key('camera_zoom_cycle_button'),
            pressedScale: 0.90,
            onTap: onTap,
            child: SizedBox(
              width: 48,
              height: 48,
              child: Center(
                child: ClipOval(
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                    child: AnimatedContainer(
                      duration: AppMotion.resolveDuration(
                        context,
                        AppMotion.state,
                      ),
                      curve: AppMotion.easeOutExpo,
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isZoomed
                            ? AppColors.darkroomPorcelain
                            : AppColors.darkroomScrim,
                      ),
                      alignment: Alignment.center,
                      child: AnimatedSwitcher(
                        duration: AppMotion.resolveDuration(
                          context,
                          const Duration(milliseconds: 110),
                        ),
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
                          key: ValueKey('$numberText-$isZoomed'),
                          maxLines: 1,
                          softWrap: false,
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text: numberText,
                                style: AppTypography.monoTelemetry(
                                  color: fg,
                                  fontSize: 12.0,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              TextSpan(
                                text: 'x',
                                style: AppTypography.monoTelemetry(
                                  color: fg.withValues(alpha: 0.85),
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w600,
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
            ),
          ),
        );
      },
    );
  }
}
