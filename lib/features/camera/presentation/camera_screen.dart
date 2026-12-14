import 'dart:async';
import 'dart:math' as math;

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
import 'package:shotti_app/features/camera/presentation/widgets/camera_viewfinder.dart';
import 'package:shotti_app/features/camera/presentation/widgets/focus_exposure_reticle.dart';
import 'package:shotti_app/features/camera/presentation/widgets/ghost_opacity_dock.dart';
import 'package:shotti_app/features/camera/presentation/widgets/ghost_overlay_layer.dart';
import 'package:shotti_app/features/camera/presentation/widgets/in_camera_reference_tray.dart';
import 'package:shotti_app/features/camera/presentation/widgets/reference_shutter_deck.dart';
import 'package:shotti_app/features/camera/presentation/widgets/viewfinder_grid_overlay.dart';
import 'package:shotti_app/features/pose_guidance/presentation/pose_guidance_controller.dart';
import 'package:shotti_app/features/recreations/domain/recreation_pair.dart';
import 'package:shotti_app/features/recreations/presentation/recreations_controller.dart';
import 'package:shotti_app/features/review/domain/photo_filter.dart';

enum _ViewfinderDragMode { none, zoom, brightness }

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
        : CameraViewMode.off;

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
      case CameraViewMode.off:
        break;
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
          'filter': PhotoFilterPreset.original,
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
        if (_viewMode == CameraViewMode.off) {
          setState(() => _viewMode = CameraViewMode.ghost);
          ref
              .read(cameraControllerProvider.notifier)
              .setDisplayMode(OverlayDisplayMode.ghost);
        }
      } else if (hadRef && !next.hasReference) {
        if (_viewMode != CameraViewMode.off ||
            _isDraggingGuide ||
            _isPeekingLive ||
            _isGuideMoreExpanded) {
          setState(() {
            _viewMode = CameraViewMode.off;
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
    final localPairs =
        ref.watch(recreationsControllerProvider).value ??
        const <RecreationPair>[];

    String? latestGalleryPath = cameraState.lastCapturedPath;
    if ((latestGalleryPath == null || latestGalleryPath.isEmpty) &&
        localPairs.isNotEmpty) {
      latestGalleryPath = localPairs.first.recreationImagePath;
    }
    if (latestGalleryPath == null || latestGalleryPath.isEmpty) {
      latestGalleryPath = cameraState.recentGalleryPath;
    }

    final showLiveOverlays =
        cameraState.isInitialized &&
        !cameraState.isLoading &&
        cameraState.errorMessage == null;

    final isLocked = cameraState.overlayTransform.isLocked;
    final isFlipped = cameraState.overlayTransform.isFlippedHorizontally;
    final showGuideOverlay =
        cameraState.hasReference && _viewMode != CameraViewMode.off;
    final isGuideGesturesActive =
        showGuideOverlay && !isLocked && !_isPeekingLive;

    final hasActiveOpticalTool =
        cameraState.timerSeconds > 0 || cameraState.isGridEnabled;

    final mediaPadding = MediaQuery.paddingOf(context);
    final headerReservedHeight = mediaPadding.top + 56.0;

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
            Column(
              children: [
                SizedBox(height: headerReservedHeight),

                // Center: Adaptive Rounded Viewfinder
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final maxW = constraints.maxWidth;
                        final maxH = constraints.maxHeight;
                        final targetRatio =
                            cameraState.resolvedPortraitAspectRatio;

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
                                borderRadius: BorderRadius.circular(24),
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
                                        errorMessage: cameraState.errorMessage,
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
                                          comparisonResult:
                                              poseState.comparisonResult,
                                          referencePose:
                                              poseState.referencePose,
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

                                      // 3. Composition Grid + subtle framing brackets inside frame
                                      IgnorePointer(
                                        child: Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            if (showLiveOverlays &&
                                                cameraState.isGridEnabled)
                                              const ViewfinderGridOverlay(),
                                            if (showLiveOverlays &&
                                                (showGuideOverlay ||
                                                    cameraState.isGridEnabled))
                                              const CustomPaint(
                                                painter:
                                                    _ViewfinderBracketsPainter(),
                                              ),
                                          ],
                                        ),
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
                                            await notifier.toggleExposureLock();
                                            _scheduleFocusReticleFade();
                                          },
                                        ),

                                      // Top-left Compact Guide Controls (`Lock` + `⋯` expandable actions)
                                      if (cameraState.hasReference)
                                        Positioned(
                                          top: 12,
                                          left: 12,
                                          child: ConstrainedBox(
                                            constraints: BoxConstraints(
                                              maxWidth: (frameW - 72).clamp(
                                                120.0,
                                                320.0,
                                              ),
                                            ),
                                            child: _CompactGuideControls(
                                              isLocked: isLocked,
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
                                              onToggleLock: () {
                                                HapticFeedback.selectionClick();
                                                notifier.toggleLock();
                                                final willBeLocked = !isLocked;
                                                _triggerStatusPill(
                                                  willBeLocked
                                                      ? 'Guide locked · Tap to focus'
                                                      : 'Guide unlocked · Drag to fit',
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
                                        ),

                                      // Minimal 1-line transient status pill (Lock / Reset only)
                                      if (_statusMessage != null)
                                        Positioned(
                                          top: cameraState.hasReference
                                              ? 62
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

                                      // Top-right single compact Zoom pill
                                      Positioned(
                                        top: 12,
                                        right: 12,
                                        child: _ViewfinderZoomCycleButton(
                                          zoomListenable:
                                              notifier.liveZoomNotifier,
                                          onTap: () => _cycleZoomPreset(
                                            cameraState,
                                            notifier,
                                          ),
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
                                                child: Container(
                                                  constraints:
                                                      const BoxConstraints(
                                                        minHeight: 48,
                                                      ),
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 15,
                                                        vertical: 8,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: AppColors
                                                        .cameraSurfaceOverlay,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          999,
                                                        ),
                                                    border: Border.all(
                                                      color: AppColors
                                                          .clayHighlight
                                                          .withValues(
                                                            alpha: 0.65,
                                                          ),
                                                    ),
                                                  ),
                                                  child: const Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Icon(
                                                        Icons
                                                            .add_photo_alternate_outlined,
                                                        color: AppColors.blush,
                                                        size: 16,
                                                      ),
                                                      SizedBox(width: 6),
                                                      Text(
                                                        'Add a reference guide',
                                                        style: TextStyle(
                                                          color: Colors.white,
                                                          fontSize: 12.5,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),

                                      // Guide Opacity Dock + Hold-to-Peek-Live in Ghost & Outline modes
                                      if (showGuideOverlay &&
                                          (_viewMode == CameraViewMode.ghost ||
                                              _viewMode ==
                                                  CameraViewMode.outline))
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

                                      // Centered Guide Mode Rail (Ghost · Outline · Split · Off) — Active Reference Only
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

                // Bottom Purpose-Built Reference Shutter Deck
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(0, 10, 0, 8),
                    child: ReferenceShutterDeck(
                      reference: cameraState.referenceImage,
                      lastTakePath: latestGalleryPath,
                      isInitialized: cameraState.isInitialized,
                      isCapturing: cameraState.isCapturing,
                      countdownRemaining: _countdownRemaining,
                      hasActiveGuide: showGuideOverlay,
                      onOpenReferenceTray: () =>
                          InCameraReferenceTray.show(context),
                      onCapturePressed: _onShutterPressed,
                      onOpenLastTake:
                          latestGalleryPath == null || latestGalleryPath.isEmpty
                          ? null
                          : () {
                              context.push(
                                '/review',
                                extra: <String, Object?>{
                                  'path': latestGalleryPath!,
                                  'filter': PhotoFilterPreset.original,
                                  'isUnsavedCapture': false,
                                },
                              );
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
                top: headerReservedHeight + 4,
                right: 12,
                child: Container(
                  key: const Key('camera_tools_panel'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.cameraSurfaceOverlay,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.14),
                      width: 0.8,
                    ),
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
                      const SizedBox(width: 6),
                      _HeaderCircleButton(
                        key: const Key('camera_grid_button'),
                        icon: Icons.grid_3x3_rounded,
                        iconColor: cameraState.isGridEnabled
                            ? AppColors.studioMint
                            : Colors.white,
                        isActive: cameraState.isGridEnabled,
                        activeColor: AppColors.studioMint,
                        semanticLabel: 'Toggle composition grid',
                        tooltip: cameraState.isGridEnabled
                            ? 'Grid on'
                            : 'Grid off',
                        onTap: () {
                          HapticFeedback.selectionClick();
                          notifier.toggleGrid();
                        },
                      ),
                    ],
                  ),
                ),
              ),

            // Top Optical Instrument Bar (5 non-scrolling controls: Back · Ratio · Flash · Tools · Switch Lens)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
                  child: Row(
                    children: [
                      _HeaderCircleButton(
                        key: const Key('camera_back_button'),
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
                          _dismissStatusPill();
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
                            cameraState.aspectRatio != CameraAspectRatio.full,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          notifier.cycleAspectRatio();
                        },
                      ),
                      const SizedBox(width: 8),
                      _HeaderCircleButton(
                        key: const Key('camera_flash_button'),
                        icon: cameraState.isFlashOn
                            ? Icons.flash_on_rounded
                            : Icons.flash_off_rounded,
                        iconColor: cameraState.isFlashOn
                            ? AppColors.sunbeam
                            : Colors.white,
                        isActive: cameraState.isFlashOn,
                        activeColor: AppColors.sunbeam,
                        semanticLabel: 'Toggle camera flash',
                        tooltip: cameraState.isFlashOn
                            ? 'Flash on'
                            : 'Flash off',
                        onTap: () {
                          HapticFeedback.selectionClick();
                          notifier.toggleFlash();
                        },
                      ),
                      const SizedBox(width: 8),
                      _ToolsInstrumentButton(
                        key: const Key('camera_tools_button'),
                        isOpen: _showToolsPanel,
                        timerSeconds: cameraState.timerSeconds,
                        hasActiveTools: hasActiveOpticalTool,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _showToolsPanel = !_showToolsPanel);
                        },
                      ),
                      const SizedBox(width: 8),
                      _HeaderCircleButton(
                        key: const Key('camera_switch_lens_button'),
                        icon: Icons.sync_rounded,
                        semanticLabel: 'Switch camera lens',
                        tooltip: 'Switch camera lens',
                        onTap: () {
                          HapticFeedback.selectionClick();
                          notifier.switchCamera();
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
    );
  }
}

class _MinimalStatusPill extends StatelessWidget {
  const _MinimalStatusPill({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.cameraSurfaceOverlay,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.14),
          width: 0.8,
        ),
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
    );
  }
}

/// Top-left compact guide controls:
/// Always visible: `Lock` / `Locked` + `⋯` expand toggle.
/// Expanded: `Mirror`, `Match`, `Reset`, and `Clear`.
class _CompactGuideControls extends StatelessWidget {
  const _CompactGuideControls({
    required this.isLocked,
    required this.isFlipped,
    required this.isMatchRatio,
    required this.isExpanded,
    required this.onToggleExpanded,
    required this.onToggleLock,
    required this.onToggleFlip,
    required this.onMatchRatio,
    required this.onReset,
    required this.onClear,
  });

  final bool isLocked;
  final bool isFlipped;
  final bool isMatchRatio;
  final bool isExpanded;
  final VoidCallback onToggleExpanded;
  final VoidCallback onToggleLock;
  final VoidCallback onToggleFlip;
  final VoidCallback onMatchRatio;
  final VoidCallback onReset;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('camera_guide_strip'),
      constraints: const BoxConstraints(minHeight: 40),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.cameraSurfaceOverlay,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isLocked
              ? AppColors.sunbeam.withValues(alpha: 0.55)
              : Colors.white.withValues(alpha: 0.14),
          width: 0.8,
        ),
      ),
      child: Wrap(
        spacing: 2,
        runSpacing: 2,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _GuideStripButton(
            key: const Key('camera_lock_button'),
            icon: isLocked ? Icons.lock_rounded : Icons.lock_open_rounded,
            label: isLocked ? 'Locked' : 'Lock',
            isSelected: isLocked,
            accent: AppColors.sunbeam,
            tooltip: isLocked ? 'Unlock guide' : 'Lock guide',
            onTap: onToggleLock,
          ),
          _GuideMoreButton(
            key: const Key('camera_guide_more_button'),
            isExpanded: isExpanded,
            onTap: onToggleExpanded,
          ),
          if (isExpanded) ...[
            _GuideStripButton(
              key: const Key('camera_flip_guide_button'),
              icon: Icons.swap_horiz_rounded,
              label: 'Mirror',
              isSelected: isFlipped,
              accent: AppColors.clayHighlight,
              tooltip: 'Mirror guide',
              onTap: onToggleFlip,
            ),
            _GuideStripButton(
              key: const Key('camera_match_ratio_button'),
              icon: Icons.aspect_ratio_rounded,
              label: 'Match',
              isSelected: isMatchRatio,
              accent: AppColors.studioMint,
              tooltip: 'Match reference aspect ratio',
              onTap: onMatchRatio,
            ),
            _GuideStripButton(
              key: const Key('camera_reset_button'),
              icon: Icons.restart_alt_rounded,
              label: 'Reset',
              isSelected: false,
              accent: Colors.white,
              tooltip: 'Reset guide geometry',
              onTap: onReset,
            ),
            _GuideStripButton(
              key: const Key('camera_remove_guide_pill_button'),
              icon: Icons.close_rounded,
              label: 'Clear',
              isSelected: false,
              accent: Colors.white,
              tooltip: 'Remove reference guide',
              onTap: onClear,
            ),
          ],
        ],
      ),
    );
  }
}

class _GuideMoreButton extends StatelessWidget {
  const _GuideMoreButton({
    super.key,
    required this.isExpanded,
    required this.onTap,
  });

  final bool isExpanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = isExpanded
        ? AppColors.clayHighlight
        : Colors.white.withValues(alpha: 0.90);
    return Semantics(
      button: true,
      toggled: isExpanded,
      label: isExpanded ? 'Collapse guide actions' : 'More guide actions',
      child: Tooltip(
        message: isExpanded ? 'Fewer guide tools' : 'More guide tools',
        child: Material(
          type: MaterialType.transparency,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 48,
              height: 48,
              child: Center(
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: isExpanded
                      ? BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.clayHighlight.withValues(
                            alpha: 0.18,
                          ),
                        )
                      : null,
                  alignment: Alignment.center,
                  child: Icon(Icons.more_horiz_rounded, size: 18, color: fg),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GuideStripButton extends StatelessWidget {
  const _GuideStripButton({
    super.key,
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.accent,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isSelected;
  final Color accent;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = isSelected ? accent : Colors.white.withValues(alpha: 0.90);
    return Semantics(
      button: true,
      toggled: isSelected,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: Material(
          type: MaterialType.transparency,
          borderRadius: BorderRadius.circular(999),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: isSelected
                  ? BoxDecoration(
                      color: accent.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(999),
                    )
                  : null,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 15, color: fg),
                  const SizedBox(width: 4),
                  Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      color: fg,
                      fontSize: 11.5,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w600,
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
    final bool highlight = isOpen || hasActiveTools;
    return Semantics(
      button: true,
      toggled: isOpen,
      label: 'Optical tools: timer and grid',
      child: Tooltip(
        message: 'Optical tools',
        child: Material(
          type: MaterialType.transparency,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 48,
              height: 48,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isOpen
                          ? AppColors.clayHighlight.withValues(alpha: 0.24)
                          : (hasActiveTools
                                ? AppColors.studioMint.withValues(alpha: 0.20)
                                : Colors.white.withValues(alpha: 0.14)),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.tune_rounded,
                      size: 20,
                      color: highlight
                          ? (isOpen
                                ? AppColors.clayHighlight
                                : AppColors.studioMint)
                          : Colors.white,
                    ),
                  ),
                  if (timerSeconds > 0)
                    Positioned(
                      top: 3,
                      right: 2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.clayHighlight,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${timerSeconds}s',
                          style: AppTypography.monoTelemetry(
                            color: AppColors.cameraBackground,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    )
                  else if (hasActiveTools)
                    Positioned(
                      top: 4,
                      right: 4,
                      child: Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.studioMint,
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
    final fg = isHighlighted ? AppColors.studioMint : Colors.white;
    return Semantics(
      button: true,
      label: 'Frame aspect ratio $label, tap to cycle',
      child: Tooltip(
        message: 'Frame ratio ($label)',
        child: Material(
          type: MaterialType.transparency,
          borderRadius: BorderRadius.circular(999),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              padding: const EdgeInsets.symmetric(vertical: 5),
              alignment: Alignment.center,
              child: Container(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 38),
                padding: const EdgeInsets.symmetric(horizontal: 11),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: isHighlighted
                      ? AppColors.studioMint.withValues(alpha: 0.22)
                      : Colors.white.withValues(alpha: 0.14),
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
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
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
      child: Tooltip(
        message: isActive ? 'Timer (${timerSeconds}s)' : 'Timer off',
        child: Material(
          type: MaterialType.transparency,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 48,
              height: 48,
              child: Center(
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isActive
                        ? AppColors.clayHighlight.withValues(alpha: 0.24)
                        : Colors.white.withValues(alpha: 0.14),
                  ),
                  alignment: Alignment.center,
                  child: isActive
                      ? FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '${timerSeconds}s',
                            style: AppTypography.monoTelemetry(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        )
                      : const Icon(
                          Icons.timer_outlined,
                          size: 20,
                          color: Colors.white,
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

/// Top header circular button matching the dark camera header instrumentation.
class _HeaderCircleButton extends StatelessWidget {
  const _HeaderCircleButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
    this.iconWidget,
    this.tooltip,
    this.isActive = false,
    this.iconColor = Colors.white,
    this.activeColor = Colors.white,
  });

  final IconData icon;
  final Widget? iconWidget;
  final String semanticLabel;
  final VoidCallback onTap;
  final String? tooltip;
  final bool isActive;
  final Color iconColor;
  final Color activeColor;

  @override
  Widget build(BuildContext context) {
    final child = Semantics(
      button: true,
      toggled: isActive,
      label: semanticLabel,
      child: Material(
        type: MaterialType.transparency,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          customBorder: const CircleBorder(),
          hoverColor: Colors.transparent,
          highlightColor: Colors.transparent,
          splashColor: Colors.white.withValues(alpha: 0.16),
          onTap: onTap,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Center(
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isActive
                      ? activeColor.withValues(alpha: 0.22)
                      : Colors.white.withValues(alpha: 0.14),
                ),
                alignment: Alignment.center,
                child: iconWidget ?? Icon(icon, size: 20, color: iconColor),
              ),
            ),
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

/// Circular zoom cycler (`1x` -> `2x` -> `4x` -> `1x`).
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
                hoverColor: Colors.transparent,
                highlightColor: Colors.transparent,
                splashColor: Colors.white.withValues(alpha: 0.18),
                onTap: onTap,
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: Center(
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0x7828282C),
                        border: Border.all(
                          color: isZoomed
                              ? AppColors.sunbeam.withValues(alpha: 0.35)
                              : Colors.white.withValues(alpha: 0.12),
                          width: 0.8,
                        ),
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
                          key: ValueKey(numberText),
                          maxLines: 1,
                          softWrap: false,
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text: numberText,
                                style: AppTypography.monoTelemetry(
                                  color: color,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              TextSpan(
                                text: 'x',
                                style: AppTypography.monoTelemetry(
                                  color: color.withValues(alpha: 0.88),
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

/// Hairline corner brackets framing the active viewfinder zone without clutter.
class _ViewfinderBracketsPainter extends CustomPainter {
  const _ViewfinderBracketsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.28)
      ..strokeWidth = 1.25
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const inset = 10.0;
    const arm = 14.0;
    final r = size.width - inset;
    final b = size.height - inset;

    canvas.drawLine(
      const Offset(inset, inset),
      const Offset(inset + arm, inset),
      paint,
    );
    canvas.drawLine(
      const Offset(inset, inset),
      const Offset(inset, inset + arm),
      paint,
    );

    canvas.drawLine(Offset(r, inset), Offset(r - arm, inset), paint);
    canvas.drawLine(Offset(r, inset), Offset(r, inset + arm), paint);

    canvas.drawLine(Offset(inset, b), Offset(inset + arm, b), paint);
    canvas.drawLine(Offset(inset, b), Offset(inset, b - arm), paint);

    canvas.drawLine(Offset(r, b), Offset(r - arm, b), paint);
    canvas.drawLine(Offset(r, b), Offset(r, b - arm), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
