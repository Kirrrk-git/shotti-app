import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/core/widgets/recreation_reference_stage.dart';
import 'package:shotti_app/core/widgets/responsive_studio_bounds.dart';
import 'package:shotti_app/core/widgets/studio_action_icons.dart';
import 'package:shotti_app/core/widgets/studio_backdrop.dart';
import 'package:shotti_app/features/camera/domain/sample_reference_item.dart';
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';
import 'package:shotti_app/features/explore/data/demo_showcase_catalog.dart';
import 'package:shotti_app/features/explore/presentation/saved_lookbook_provider.dart';
import 'package:shotti_app/features/shell/presentation/app_shell.dart';

/// Swipeable 4-way card-stack Discover screen:
/// - Dragging Left/Right fills X (Scarlet) or Heart (Magenta-Pink) with a live liquid wave
///   & waterline icon inversion; quick taps use clean centered pulses & micro-nudges without water fill.
/// - Clean single-step Undo returns the previous card quietly (zero edge glows or button fills).
/// - Steeply slanted (`~11.7 deg`) side cards whose lower edges stay tucked strictly behind the
///   center card (zero bottom protrusion, zero top-corner gap).
/// - Live swipe-down GPU silk cloth-vacuum starts warping immediately as you pull down, seamlessly
///   continuing into the center Save button on release.
/// - Live swipe-up tilt + shrink seamlessly hands off into a curved banked flight into the Burger Menu
///   (with no gray top highlight).
class DiscoverSwipeScreen extends ConsumerStatefulWidget {
  const DiscoverSwipeScreen({super.key});

  @override
  ConsumerState<DiscoverSwipeScreen> createState() =>
      _DiscoverSwipeScreenState();
}

class _DiscoverCardItem {
  const _DiscoverCardItem({
    required this.id,
    required this.creatorName,
    required this.creatorHandle,
    required this.creatorAvatarAsset,
    required this.styleTag,
    required this.description,
    required this.chipPrimary,
    required this.chipSecondary,
    required this.recreationAsset,
    required this.referenceAsset,
    required this.sample,
  });

  final String id;
  final String creatorName;
  final String creatorHandle;
  final String creatorAvatarAsset;
  final String styleTag;
  final String description;
  final String chipPrimary;
  final String chipSecondary;
  final String recreationAsset;
  final String referenceAsset;
  final SampleReferenceItem sample;
}

enum _DiscoverActionKind { dislike, like, save, maybeLater }

class _DiscoverLastAction {
  const _DiscoverLastAction({
    required this.cardIndex,
    required this.action,
    required this.sampleId,
    required this.wasAlreadySaved,
    required this.wasAlreadyLiked,
    required this.wasAlreadySkipped,
    required this.previousLastDisliked,
    required this.previousLastLoved,
  });

  final int cardIndex;
  final _DiscoverActionKind action;
  final String sampleId;
  final bool wasAlreadySaved;
  final bool wasAlreadyLiked;
  final bool wasAlreadySkipped;
  final _DiscoverCardItem? previousLastDisliked;
  final _DiscoverCardItem? previousLastLoved;
}

class _DiscoverSwipeScreenState extends ConsumerState<DiscoverSwipeScreen>
    with TickerProviderStateMixin {
  static const Color _saveYellow = Color(0xFFFFC400);
  static const Color _saveYellowGlow = Color(0xFFFFD426);
  static const Color _dislikeScarlet = Color(0xFFE01414);
  static const Color _loveMagentaPink = Color(0xFFFF3EB5);

  // Reference carousel-stack geometry matching the attached top & bottom crops:
  // subtle ~3.6 deg outward slant (`0.062 rad`), `0.80` scale with slight downward
  // offset (`+10dp`) so tops sit well below the center card with a clean airy gap
  // and bottoms sit slightly elevated above the center card's bottom edge.
  static const double _sideOffsetFactor = 0.86;
  static const double _sideRestDy = 10.0;
  static const double _sideRestAngle =
      0.118; // ~6.8 deg symmetrical outward slant
  static const double _sideRestScale = 0.80;
  static const double _sideRestOpacity = 0.68;

  final GlobalKey _stageStackKey = GlobalKey();
  final GlobalKey _cardContainerKey = GlobalKey();
  final GlobalKey _cardBoundaryKey = GlobalKey();
  final GlobalKey _saveButtonKey = GlobalKey();
  final GlobalKey _burgerMenuKey = GlobalKey();

  late final List<_DiscoverCardItem> _cards;
  late final AnimationController _tuckController;
  late final AnimationController _snapBackController;
  late final AnimationController _centerReactionController;
  late final AnimationController _saveVacuumController;
  late final AnimationController _savePopController;
  late final AnimationController _skipFlightController;
  late final AnimationController _burgerCatchController;
  late final AnimationController _dislikeBtnController;
  late final AnimationController _likeBtnController;
  late final AnimationController _undoSlideController;
  late final AnimationController _wavePhaseController;

  final Map<String, ui.Image> _decodedImageCache = {};
  final Set<String> _maybeLaterIds = {};

  int _currentIndex = 0;
  double _dragDx = 0.0;
  double _dragDy = 0.0;
  bool _showingReference = false;

  // Stable side preview cards: Left = last X'd card, Right = last Loved card.
  _DiscoverCardItem? _lastDislikedCard;
  _DiscoverCardItem? _lastLovedCard;

  // Single-step Undo state (reverts only the most recent action, quietly).
  _DiscoverLastAction? _lastAction;
  Offset _undoFromOffset = Offset.zero;
  Offset _undoCurrentOffset = Offset.zero;

  // Smooth 2-phase arc-and-tuck transition state for X / Heart.
  _DiscoverActionKind? _tuckingAction;
  bool _tuckTriggeredByDrag = false;
  double _tuckStartDx = 0.0;
  double _tuckStartDy = 0.0;
  double _tuckStartAngle = 0.0;
  double _tuckStartFill = 0.0;

  // Stationary centered reaction emblem state.
  _DiscoverActionKind? _centerReactionKind;

  // Snap-back state when drag is released below threshold.
  Offset _snapStartOffset = Offset.zero;

  // GPU silk cloth-vacuum warp state (Save / Live Swipe Down).
  bool _isVacuuming = false;
  bool _isLiveDownDragging = false;
  bool _popTriggeredForVacuum = false;
  ui.Image? _vacuumImage;
  ui.Image? _liveCardSnapshot;
  bool _isCapturingSnapshot = false;
  bool _vacuumImageIsFullCard = false;
  Rect _vacuumStartRect = Rect.zero;
  Offset _vacuumTargetCenter = Offset.zero;

  // Dedicated Swipe-Up banked flight into top-right Burger Menu state.
  bool _isFlyingToMenu = false;
  bool _burgerCatchTriggered = false;
  String? _flyingAssetPath;
  Rect _flyStartRect = Rect.zero;
  Offset _flyStartCenter = Offset.zero;
  double _flyStartScale = 1.0;
  double _flyStartTilt = 0.0;
  double _flyStartOpacity = 1.0;
  Offset _flyTargetCenter = Offset.zero;
  // Vector from resting card center to top-right Burger Menu center for live bounded swipe-up.
  Offset _liveToMenuDelta = const Offset(120, -240);

  // Active pointer counter inside the card deck zone so AppShellPager stays locked
  // exclusively while touching the cards (header & bottom dock still swipe tabs freely!).
  int _activeCardDeckPointers = 0;

  void _onCardDeckPointerDown(PointerDownEvent _) {
    _activeCardDeckPointers++;
    if (!AppShellPager.isSwipeLocked.value) {
      AppShellPager.isSwipeLocked.value = true;
    }
  }

  void _onCardDeckPointerEnd(PointerEvent _) {
    _activeCardDeckPointers = math.max(0, _activeCardDeckPointers - 1);
    if (_activeCardDeckPointers == 0 && AppShellPager.isSwipeLocked.value) {
      AppShellPager.isSwipeLocked.value = false;
    }
  }

  @override
  void initState() {
    super.initState();
    _cards = _buildCards();
    _precacheActiveImages();

    _wavePhaseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();

    _tuckController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 440),
        )..addStatusListener((status) {
          if (status == AnimationStatus.completed &&
              _tuckingAction != null &&
              mounted) {
            final _DiscoverCardItem finishedCard = _cards[_currentIndex];
            final _DiscoverActionKind finishedKind = _tuckingAction!;
            setState(() {
              if (finishedKind == _DiscoverActionKind.dislike) {
                _lastDislikedCard = finishedCard;
              } else if (finishedKind == _DiscoverActionKind.like) {
                _lastLovedCard = finishedCard;
              }
              _tuckingAction = null;
              _tuckTriggeredByDrag = false;
              _currentIndex = (_currentIndex + 1) % _cards.length;
              _dragDx = 0.0;
              _dragDy = 0.0;
              _showingReference = false;
            });
            _precacheActiveImages();
          }
        });

    _snapBackController =
        AnimationController(
            vsync: this,
            duration: const Duration(milliseconds: 240),
          )
          ..addListener(() {
            final double t = Curves.easeOutCubic.transform(
              _snapBackController.value,
            );
            final Offset lerped = Offset.lerp(
              _snapStartOffset,
              Offset.zero,
              t,
            )!;
            setState(() {
              _dragDx = lerped.dx;
              _dragDy = lerped.dy;
            });
          })
          ..addStatusListener((status) {
            if (status == AnimationStatus.completed && mounted) {
              setState(() {
                _isLiveDownDragging = false;
              });
            }
          });

    _centerReactionController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 780),
        )..addStatusListener((status) {
          if (status == AnimationStatus.completed && mounted) {
            setState(() => _centerReactionKind = null);
          }
        });

    _saveVacuumController =
        AnimationController(
            vsync: this,
            duration: const Duration(milliseconds: 480),
          )
          ..addListener(() {
            if (_isVacuuming &&
                !_popTriggeredForVacuum &&
                _saveVacuumController.value >= 0.84) {
              _popTriggeredForVacuum = true;
              _savePopController.forward(from: 0);
            }
          })
          ..addStatusListener((status) {
            if (status == AnimationStatus.completed && mounted) {
              setState(() {
                _isVacuuming = false;
                _isLiveDownDragging = false;
                _popTriggeredForVacuum = false;
                _vacuumImage = null;
                _vacuumImageIsFullCard = false;
                _disposeLiveSnapshot();
                _currentIndex = (_currentIndex + 1) % _cards.length;
                _showingReference = false;
              });
              _precacheActiveImages();
            }
          });

    _savePopController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    );

    _skipFlightController =
        AnimationController(
            vsync: this,
            duration: const Duration(milliseconds: 400),
          )
          ..addListener(() {
            if (_isFlyingToMenu &&
                !_burgerCatchTriggered &&
                _skipFlightController.value >= 0.78) {
              _burgerCatchTriggered = true;
              _burgerCatchController.forward(from: 0);
            }
          })
          ..addStatusListener((status) {
            if (status == AnimationStatus.completed && mounted) {
              setState(() {
                _isFlyingToMenu = false;
                _burgerCatchTriggered = false;
                _flyingAssetPath = null;
                _currentIndex = (_currentIndex + 1) % _cards.length;
                _showingReference = false;
              });
              _precacheActiveImages();
            }
          });

    _burgerCatchController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    );

    _dislikeBtnController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );

    _likeBtnController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );

    // Undo uses its own `_undoCurrentOffset` so `_dragDx`/`_dragDy` stay 0
    // (ZERO edge lighting, ZERO liquid fill on Undo!).
    _undoSlideController =
        AnimationController(
            vsync: this,
            duration: const Duration(milliseconds: 280),
          )
          ..addListener(() {
            final double t = Curves.easeOutCubic.transform(
              _undoSlideController.value,
            );
            setState(() {
              _undoCurrentOffset = Offset.lerp(
                _undoFromOffset,
                Offset.zero,
                t,
              )!;
            });
          })
          ..addStatusListener((status) {
            if (status == AnimationStatus.completed && mounted) {
              setState(() => _undoCurrentOffset = Offset.zero);
            }
          });
  }

  List<_DiscoverCardItem> _buildCards() {
    final pairs = DemoShowcaseCatalog.demoProfilePairs;
    final explore = DemoShowcaseCatalog.exploreItems;
    final friends = DemoShowcaseCatalog.demoFriends;
    return [
      _DiscoverCardItem(
        id: pairs[2].id,
        creatorName: 'Aira Lin',
        creatorHandle: '@aira.light',
        creatorAvatarAsset: friends[2].avatarAsset,
        styleTag: 'PORTRAIT',
        description: 'Matched the warm garden backlight at 35% ghost and let the foreground blooms soften the frame.',
        chipPrimary: '35% ghost guide',
        chipSecondary: 'Golden Hour',
        recreationAsset: pairs[2].recreationAsset,
        referenceAsset: pairs[2].referenceAsset,
        sample: pairs[2].sample,
      ),
      _DiscoverCardItem(
        id: pairs[0].id,
        creatorName: 'Mika Tan',
        creatorHandle: '@mika.frames',
        creatorAvatarAsset: friends[0].avatarAsset,
        styleTag: 'FLAT-LAY',
        description: 'Lined the cup handle and open journal spine along the lower third under soft morning window light.',
        chipPrimary: '3x3 grid match',
        chipSecondary: 'Tabletop Study',
        recreationAsset: pairs[0].recreationAsset,
        referenceAsset: pairs[0].referenceAsset,
        sample: pairs[0].sample,
      ),
      _DiscoverCardItem(
        id: pairs[1].id,
        creatorName: 'Kenji Sato',
        creatorHandle: '@kenji.raw',
        creatorAvatarAsset: friends[1].avatarAsset,
        styleTag: 'STREET PORTRAIT',
        description: 'Angled 10° into the sunset alley to catch the exact shoulder rim glow and crisp horizon.',
        chipPrimary: 'Horizon leveled',
        chipSecondary: 'Backlit Rim',
        recreationAsset: pairs[1].recreationAsset,
        referenceAsset: pairs[1].referenceAsset,
        sample: pairs[1].sample,
      ),
      _DiscoverCardItem(
        id: pairs[3].id,
        creatorName: 'Sora Park',
        creatorHandle: '@sora.film',
        creatorAvatarAsset: friends[4].avatarAsset,
        styleTag: 'ARCHITECTURE',
        description: 'Locked the center vanishing lines on the atrium floor and tilted up for clean architectural symmetry.',
        chipPrimary: 'Symmetry lock',
        chipSecondary: '3:4 Perspective',
        recreationAsset: pairs[3].recreationAsset,
        referenceAsset: pairs[3].referenceAsset,
        sample: pairs[3].sample,
      ),
      _DiscoverCardItem(
        id: explore[3].sample.id,
        creatorName: 'Drew Reyes',
        creatorHandle: '@drew.optics',
        creatorAvatarAsset: friends[3].avatarAsset,
        styleTag: 'INDOOR LIGHT',
        description: 'Turned 30° toward diffused window light with relaxed shoulders for a calm studio portrait mood.',
        chipPrimary: '30° head angle',
        chipSecondary: 'Window Light',
        recreationAsset: explore[3].sample.assetPath,
        referenceAsset: pairs[1].referenceAsset,
        sample: explore[3].sample,
      ),
      _DiscoverCardItem(
        id: explore[6].sample.id,
        creatorName: 'Hana Sato',
        creatorHandle: '@hana.softlight',
        creatorAvatarAsset: 'assets/demo_gallery/demo_botanical_shadow.jpg',
        styleTag: 'SHADOW STUDY',
        description: 'Shot perpendicular to sunlit plaster at 4 PM to trace crisp botanical leaf shadows cleanly.',
        chipPrimary: 'Shadow outline',
        chipSecondary: 'Minimalist',
        recreationAsset: explore[6].sample.assetPath,
        referenceAsset: explore[2].sample.assetPath,
        sample: explore[6].sample,
      ),
    ];
  }

  Future<ui.Image?> _loadUiImage(String assetPath) async {
    final ui.Image? cached = _decodedImageCache[assetPath];
    if (cached != null) return cached;
    try {
      final ByteData data = await rootBundle.load(assetPath);
      final ui.Codec codec = await ui.instantiateImageCodec(
        data.buffer.asUint8List(),
        targetWidth: 540,
      );
      final ui.FrameInfo frame = await codec.getNextFrame();
      if (!mounted) {
        frame.image.dispose();
        return null;
      }
      _decodedImageCache[assetPath] = frame.image;
      return frame.image;
    } catch (_) {
      return null;
    }
  }

  void _precacheActiveImages() {
    final _DiscoverCardItem current = _cards[_currentIndex];
    final _DiscoverCardItem next = _cards[(_currentIndex + 1) % _cards.length];
    unawaited(_loadUiImage(current.recreationAsset));
    unawaited(_loadUiImage(current.referenceAsset));
    unawaited(_loadUiImage(next.recreationAsset));
    unawaited(_loadUiImage(next.referenceAsset));
  }

  @override
  void dispose() {
    if (_activeCardDeckPointers > 0) {
      _activeCardDeckPointers = 0;
      AppShellPager.isSwipeLocked.value = false;
    }
    _wavePhaseController.dispose();
    _tuckController.dispose();
    _snapBackController.dispose();
    _centerReactionController.dispose();
    _saveVacuumController.dispose();
    _savePopController.dispose();
    _skipFlightController.dispose();
    _burgerCatchController.dispose();
    _dislikeBtnController.dispose();
    _likeBtnController.dispose();
    _undoSlideController.dispose();
    _disposeLiveSnapshot();
    for (final ui.Image img in _decodedImageCache.values) {
      img.dispose();
    }
    _decodedImageCache.clear();
    super.dispose();
  }

  void _disposeLiveSnapshot() {
    _liveCardSnapshot?.dispose();
    _liveCardSnapshot = null;
  }

  /// Captures the full rendered card (rounded corners + Reference thumbnail + Camera icon +
  /// creator avatar, name, description, and pills) via `RepaintBoundary` so everything
  /// warps seamlessly as rounded silk cloth!
  Future<ui.Image?> _captureFullCardSnapshot() async {
    if (_isCapturingSnapshot) return _liveCardSnapshot;
    final RenderRepaintBoundary? boundary =
        _cardBoundaryKey.currentContext?.findRenderObject()
            as RenderRepaintBoundary?;
    if (boundary == null) return null;
    _isCapturingSnapshot = true;
    try {
      final double dpr = MediaQuery.devicePixelRatioOf(context).clamp(1.5, 2.5);
      final ui.Image img = await boundary.toImage(pixelRatio: dpr);
      if (!mounted) {
        img.dispose();
        return null;
      }
      _disposeLiveSnapshot();
      _liveCardSnapshot = img;
      return img;
    } catch (_) {
      return null;
    } finally {
      _isCapturingSnapshot = false;
    }
  }

  bool get _isBusy =>
      _tuckingAction != null ||
      _isVacuuming ||
      _isFlyingToMenu ||
      _undoSlideController.isAnimating;

  void _saveLastAction(_DiscoverCardItem item, _DiscoverActionKind action) {
    _lastAction = _DiscoverLastAction(
      cardIndex: _currentIndex,
      action: action,
      sampleId: item.sample.id,
      wasAlreadySaved: ref.read(savedLookbookProvider).contains(item.sample.id),
      wasAlreadyLiked: ref.read(likedExploreProvider).contains(item.sample.id),
      wasAlreadySkipped: _maybeLaterIds.contains(item.sample.id),
      previousLastDisliked: _lastDislikedCard,
      previousLastLoved: _lastLovedCard,
    );
  }

  /// Captures resting card rect & Save button center for instant frame-1 live cloth vacuum.
  bool _captureVacuumGeometry(_DiscoverCardItem item) {
    final RenderBox? stageBox =
        _stageStackKey.currentContext?.findRenderObject() as RenderBox?;
    final RenderBox? cardBox =
        _cardContainerKey.currentContext?.findRenderObject() as RenderBox?;
    final RenderBox? btnBox =
        _saveButtonKey.currentContext?.findRenderObject() as RenderBox?;

    final String assetPath = _showingReference
        ? item.referenceAsset
        : item.recreationAsset;
    final ui.Image? fallbackImg = _decodedImageCache[assetPath];
    final ui.Image? chosenImg = _liveCardSnapshot ?? fallbackImg;

    if (stageBox == null ||
        cardBox == null ||
        btnBox == null ||
        chosenImg == null) {
      return false;
    }

    final Offset cardTopLeft = stageBox.globalToLocal(
      cardBox.localToGlobal(Offset.zero),
    );
    final Offset btnCenter = stageBox.globalToLocal(
      btnBox.localToGlobal(btnBox.size.center(Offset.zero)),
    );

    _vacuumImage = chosenImg;
    _vacuumImageIsFullCard = _liveCardSnapshot != null;
    _vacuumStartRect = cardTopLeft & cardBox.size;
    _vacuumTargetCenter = btnCenter;

    final RenderBox? menuBox =
        _burgerMenuKey.currentContext?.findRenderObject() as RenderBox?;
    if (menuBox != null) {
      final Offset menuCenter = stageBox.globalToLocal(
        menuBox.localToGlobal(menuBox.size.center(Offset.zero)),
      );
      _liveToMenuDelta = menuCenter - _vacuumStartRect.center;
    }
    return true;
  }

  void _triggerHorizontalAction({
    required bool isLike,
    required bool fromDrag,
  }) {
    if (_isBusy) return;
    _snapBackController.stop();
    final _DiscoverCardItem active = _cards[_currentIndex];
    final _DiscoverActionKind action = isLike
        ? _DiscoverActionKind.like
        : _DiscoverActionKind.dislike;
    _saveLastAction(active, action);

    if (isLike) {
      HapticFeedback.mediumImpact();
      final notifier = ref.read(likedExploreProvider.notifier);
      if (!ref.read(likedExploreProvider).contains(active.sample.id)) {
        notifier.toggle(active.sample.id);
      }
      _likeBtnController.forward(from: 0);
    } else {
      HapticFeedback.lightImpact();
      _dislikeBtnController.forward(from: 0);
    }

    if (!AppMotion.reduceMotion(context)) {
      setState(() => _centerReactionKind = action);
      _centerReactionController.forward(from: 0);
    }

    if (AppMotion.reduceMotion(context)) {
      setState(() {
        if (isLike) {
          _lastLovedCard = active;
        } else {
          _lastDislikedCard = active;
        }
        _currentIndex = (_currentIndex + 1) % _cards.length;
        _dragDx = 0.0;
        _dragDy = 0.0;
        _showingReference = false;
      });
      _precacheActiveImages();
      return;
    }

    final double currentProgressX = (_dragDx / 150.0).clamp(-1.0, 1.0);
    setState(() {
      _tuckingAction = action;
      _tuckTriggeredByDrag = fromDrag;
      _tuckStartDx = _dragDx;
      _tuckStartDy = _dragDy;
      _tuckStartAngle = currentProgressX * 0.11;
      _tuckStartFill = fromDrag
          ? (isLike
                ? currentProgressX.clamp(0.0, 1.0)
                : (-currentProgressX).clamp(0.0, 1.0))
          : 0.0;
    });
    _tuckController.forward(from: 0);
  }

  Future<void> _triggerSaveAction(
    _DiscoverCardItem item, {
    double initialProgress = 0.0,
  }) async {
    if (_isBusy) return;
    _snapBackController.stop();
    HapticFeedback.mediumImpact();
    _saveLastAction(item, _DiscoverActionKind.save);

    final notifier = ref.read(savedLookbookProvider.notifier);
    if (!ref.read(savedLookbookProvider).contains(item.sample.id)) {
      notifier.toggle(item.sample.id);
    }

    if (AppMotion.reduceMotion(context)) {
      _savePopController.forward(from: 0);
      setState(() {
        _isLiveDownDragging = false;
        _currentIndex = (_currentIndex + 1) % _cards.length;
        _dragDx = 0.0;
        _dragDy = 0.0;
        _showingReference = false;
      });
      _precacheActiveImages();
      return;
    }

    if (_liveCardSnapshot == null) {
      await _captureFullCardSnapshot();
    }
    if (!mounted) return;
    if (_liveCardSnapshot == null) {
      final String assetPath = _showingReference
          ? item.referenceAsset
          : item.recreationAsset;
      await _loadUiImage(assetPath);
      if (!mounted) return;
    }

    final bool ready = _captureVacuumGeometry(item);
    if (!ready) {
      _savePopController.forward(from: 0);
      setState(() {
        _isLiveDownDragging = false;
        _currentIndex = (_currentIndex + 1) % _cards.length;
        _dragDx = 0.0;
        _dragDy = 0.0;
        _showingReference = false;
      });
      return;
    }

    setState(() {
      _dragDx = 0.0;
      _dragDy = 0.0;
      _isLiveDownDragging = false;
      _popTriggeredForVacuum = false;
      _isVacuuming = true;
    });
    _saveVacuumController.forward(from: initialProgress.clamp(0.0, 0.72));
  }

  void _triggerMaybeLaterSwipeUp(_DiscoverCardItem item) {
    if (_isBusy) return;
    _snapBackController.stop();
    HapticFeedback.selectionClick();
    _saveLastAction(item, _DiscoverActionKind.maybeLater);

    _maybeLaterIds.add(item.sample.id);

    if (AppMotion.reduceMotion(context)) {
      _burgerCatchController.forward(from: 0);
      setState(() {
        _currentIndex = (_currentIndex + 1) % _cards.length;
        _dragDx = 0.0;
        _dragDy = 0.0;
        _showingReference = false;
      });
      _precacheActiveImages();
      return;
    }

    final RenderBox? stageBox =
        _stageStackKey.currentContext?.findRenderObject() as RenderBox?;
    final RenderBox? cardBox =
        _cardContainerKey.currentContext?.findRenderObject() as RenderBox?;
    final RenderBox? menuBox =
        _burgerMenuKey.currentContext?.findRenderObject() as RenderBox?;

    if (stageBox == null || cardBox == null || menuBox == null) {
      _burgerCatchController.forward(from: 0);
      setState(() {
        _currentIndex = (_currentIndex + 1) % _cards.length;
        _dragDx = 0.0;
        _dragDy = 0.0;
        _showingReference = false;
      });
      return;
    }

    final Offset cardTopLeft = stageBox.globalToLocal(
      cardBox.localToGlobal(Offset.zero),
    );
    final Offset menuCenter = stageBox.globalToLocal(
      menuBox.localToGlobal(menuBox.size.center(Offset.zero)),
    );

    // Match the exact bounded live swipe-up pose (position toward menu, scale, tilt) for seamless handoff!
    final double upPull = (-_dragDy / 170.0).clamp(0.0, 1.0);
    final double easedUp = Curves.easeOutQuad.transform(upPull);
    final Offset toMenu = menuCenter - (cardTopLeft & cardBox.size).center;
    final Offset liveOffset = Offset(
      toMenu.dx * 0.72 * easedUp,
      toMenu.dy * 0.65 * easedUp,
    );
    final double liveScale = ui.lerpDouble(1.0, 0.42, easedUp)!;
    final double liveTilt = 0.42 * easedUp;
    final double fadeT = ((easedUp - 0.30) / 0.70).clamp(0.0, 1.0);
    final double liveOpacity = ui.lerpDouble(1.0, 0.28, fadeT)!;

    final Rect restRect = cardTopLeft & cardBox.size;

    setState(() {
      _flyStartRect = restRect;
      _flyStartCenter = restRect.center + liveOffset;
      _flyStartScale = liveScale;
      _flyStartTilt = liveTilt;
      _flyStartOpacity = liveOpacity;
      _dragDx = 0.0;
      _dragDy = 0.0;
      _flyingAssetPath = _showingReference
          ? item.referenceAsset
          : item.recreationAsset;
      _flyTargetCenter = menuCenter;
      _burgerCatchTriggered = false;
      _isFlyingToMenu = true;
    });
    _skipFlightController.forward(from: 0);
  }

  /// Quiet single-step Undo: reverts ONLY the most recent action with zero edge lighting or button fill.
  void _onUndoPressed() {
    final _DiscoverLastAction? last = _lastAction;
    if (_isBusy || last == null) return;
    HapticFeedback.selectionClick();
    _lastAction = null;

    if (last.action == _DiscoverActionKind.save && !last.wasAlreadySaved) {
      final savedNotifier = ref.read(savedLookbookProvider.notifier);
      if (ref.read(savedLookbookProvider).contains(last.sampleId)) {
        savedNotifier.toggle(last.sampleId);
      }
    } else if (last.action == _DiscoverActionKind.like &&
        !last.wasAlreadyLiked) {
      final likedNotifier = ref.read(likedExploreProvider.notifier);
      if (ref.read(likedExploreProvider).contains(last.sampleId)) {
        likedNotifier.toggle(last.sampleId);
      }
    } else if (last.action == _DiscoverActionKind.maybeLater &&
        !last.wasAlreadySkipped) {
      _maybeLaterIds.remove(last.sampleId);
    }

    final Offset startFrom = switch (last.action) {
      _DiscoverActionKind.dislike => const Offset(-130, -18),
      _DiscoverActionKind.like => const Offset(130, -18),
      _DiscoverActionKind.save => const Offset(0, 160),
      _DiscoverActionKind.maybeLater => const Offset(95, -180),
    };

    setState(() {
      _lastDislikedCard = last.previousLastDisliked;
      _lastLovedCard = last.previousLastLoved;
      _currentIndex = last.cardIndex;
      _showingReference = false;
      _centerReactionKind = null;
      _dragDx = 0.0;
      _dragDy = 0.0;
      _undoFromOffset = AppMotion.reduceMotion(context)
          ? Offset.zero
          : startFrom;
      _undoCurrentOffset = _undoFromOffset;
    });
    if (!AppMotion.reduceMotion(context)) {
      _undoSlideController.forward(from: 0);
    }
  }

  void _onHorizontalDragUpdate(DragUpdateDetails details) {
    if (_isBusy) return;
    _snapBackController.stop();
    setState(() {
      _isLiveDownDragging = false;
      _dragDx += details.delta.dx;
      _dragDy = 0.0;
    });
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    if (_isBusy) return;
    final double vx = details.velocity.pixelsPerSecond.dx;
    if (_dragDx < -82 || vx < -500) {
      _triggerHorizontalAction(isLike: false, fromDrag: true);
    } else if (_dragDx > 82 || vx > 500) {
      _triggerHorizontalAction(isLike: true, fromDrag: true);
    } else {
      _snapStartOffset = Offset(_dragDx, _dragDy);
      _snapBackController.forward(from: 0);
    }
  }

  void _onVerticalDragStart(DragStartDetails details) {
    if (_isBusy) return;
    _snapBackController.stop();
    // Capture resting geometry immediately + grab full rounded-card snapshot (with all UI overlays!)
    _captureVacuumGeometry(_cards[_currentIndex]);
    unawaited(
      _captureFullCardSnapshot().then((snapshot) {
        if (snapshot != null &&
            mounted &&
            (_isLiveDownDragging || _isVacuuming)) {
          setState(() {
            _vacuumImage = snapshot;
            _vacuumImageIsFullCard = true;
          });
        }
      }),
    );
  }

  void _onVerticalDragUpdate(DragUpdateDetails details) {
    if (_isBusy) return;
    _snapBackController.stop();
    final double nextDy = _dragDy + details.delta.dy;
    final bool pullingDown = nextDy > 3.0;
    if (pullingDown && !_isLiveDownDragging) {
      _captureVacuumGeometry(_cards[_currentIndex]);
    }
    setState(() {
      _dragDy = nextDy;
      _dragDx = 0.0;
      _isLiveDownDragging = pullingDown && _vacuumImage != null;
    });
  }

  void _onVerticalDragEnd(DragEndDetails details) {
    if (_isBusy) return;
    final double vy = details.velocity.pixelsPerSecond.dy;
    if (_dragDy > 62 || vy > 460) {
      final double currentLiveProgress = (_dragDy / 175.0).clamp(0.0, 0.84);
      unawaited(
        _triggerSaveAction(
          _cards[_currentIndex],
          initialProgress: currentLiveProgress,
        ),
      );
    } else if (_dragDy < -62 || vy < -460) {
      _triggerMaybeLaterSwipeUp(_cards[_currentIndex]);
    } else {
      _snapStartOffset = Offset(_dragDx, _dragDy);
      _snapBackController.forward(from: 0);
    }
  }

  void _openInCamera(SampleReferenceItem sample) {
    HapticFeedback.selectionClick();
    unawaited(
      ref
          .read(cameraControllerProvider.notifier)
          .selectSampleReference(sample)
          .catchError((_) {}),
    );
    context.push('/capture');
  }

  void _openDiscoverShelfSheet() {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return Consumer(
          builder: (context, ref, _) {
            final savedIds = ref.watch(savedLookbookProvider);
            final likedIds = ref.watch(likedExploreProvider);

            final List<_DiscoverCardItem> savedCards = _cards
                .where((c) => savedIds.contains(c.sample.id))
                .toList();
            final List<_DiscoverCardItem> likedCards = _cards
                .where((c) => likedIds.contains(c.sample.id))
                .toList();
            final List<_DiscoverCardItem> maybeLaterCards = _cards
                .where((c) => _maybeLaterIds.contains(c.sample.id))
                .toList();

            return Container(
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.divider,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Your Discover Shelf',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _ShelfMenuTile(
                      icon: const StudioActionIcon(
                        type: StudioActionIconType.bookmark,
                        color: _saveYellow,
                        isFilled: true,
                        size: 20,
                      ),
                      iconBg: _saveYellow.withValues(alpha: 0.16),
                      title: 'Saved Lookbook',
                      subtitle: 'References bookmarked to recreate',
                      count: savedCards.length,
                      onTap: () {
                        Navigator.of(sheetCtx).pop();
                        _showShelfCollectionSheet(
                          title: 'Saved Lookbook',
                          emptyHint: 'Swipe down or tap Save on any Discover card to collect references here.',
                          items: savedCards,
                        );
                      },
                    ),
                    const Divider(height: 1),
                    _ShelfMenuTile(
                      icon: const StudioActionIcon(
                        type: StudioActionIconType.heart,
                        color: _loveMagentaPink,
                        isFilled: true,
                        size: 20,
                      ),
                      iconBg: _loveMagentaPink.withValues(alpha: 0.14),
                      title: 'Loved Shots',
                      subtitle: 'Recreations you hearted',
                      count: likedCards.length,
                      onTap: () {
                        Navigator.of(sheetCtx).pop();
                        _showShelfCollectionSheet(
                          title: 'Loved Shots',
                          emptyHint: 'Swipe right or tap Heart on shots you love to revisit them here.',
                          items: likedCards,
                        );
                      },
                    ),
                    const Divider(height: 1),
                    _ShelfMenuTile(
                      icon: const Icon(
                        Icons.schedule_rounded,
                        color: AppColors.textPrimary,
                        size: 20,
                      ),
                      iconBg: AppColors.surfaceSoft,
                      title: 'Maybe Later',
                      subtitle: 'Undecided shots tucked away to revisit',
                      count: maybeLaterCards.length,
                      onTap: () {
                        Navigator.of(sheetCtx).pop();
                        _showShelfCollectionSheet(
                          title: 'Maybe Later',
                          emptyHint: 'Swipe up on any shot you want to set aside and decide on later.',
                          items: maybeLaterCards,
                        );
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showShelfCollectionSheet({
    required String title,
    required String emptyHint,
    required List<_DiscoverCardItem> items,
  }) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.72,
          ),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.divider,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                        ),
                      ),
                    ),
                    Text(
                      '${items.length}',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 34,
                      horizontal: 12,
                    ),
                    child: Text(
                      emptyHint,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: AppColors.textMuted,
                        height: 1.45,
                      ),
                    ),
                  )
                else
                  Flexible(
                    child: GridView.builder(
                      shrinkWrap: true,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 0.76,
                          ),
                      itemCount: items.length,
                      itemBuilder: (context, idx) {
                        final item = items[idx];
                        return SpringPressable(
                          pressedScale: 0.96,
                          onTap: () {
                            Navigator.of(sheetCtx).pop();
                            _openInCamera(item.sample);
                          },
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Image.asset(
                                  item.recreationAsset,
                                  fit: BoxFit.cover,
                                  cacheWidth: 420,
                                ),
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.transparent,
                                        Colors.black.withValues(alpha: 0.65),
                                      ],
                                      stops: const [0.55, 1.0],
                                    ),
                                  ),
                                ),
                                Positioned(
                                  left: 10,
                                  right: 10,
                                  bottom: 10,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        item.creatorName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        item.styleTag,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: Colors.white.withValues(
                                            alpha: 0.78,
                                          ),
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Seamless 2-phase arc-and-tuck transform landing pixel-for-pixel in the upright,
  /// vertically centered side-stack slot matching the reference carousel layout.
  ({
    double dx,
    double dy,
    double angle,
    double scale,
    double opacity,
    bool isBehindCenter,
  })
  _computeTuckPose(double cardWidth, double t) {
    final bool isLike = _tuckingAction == _DiscoverActionKind.like;
    final double dir = isLike ? 1.0 : -1.0;

    final double peakDx = dir * cardWidth * 0.96;
    const double peakDy = 0.0;
    final double peakAngle = dir * 0.06;
    const double peakScale = 0.90;

    final double restDx = dir * cardWidth * _sideOffsetFactor;
    final double restAngle = dir * _sideRestAngle;

    const double split = 0.50;
    if (t < split) {
      final double p = Curves.easeOutCubic.transform(t / split);
      return (
        dx: ui.lerpDouble(_tuckStartDx, peakDx, p)!,
        dy: ui.lerpDouble(_tuckStartDy, peakDy, p)!,
        angle: ui.lerpDouble(_tuckStartAngle, peakAngle, p)!,
        scale: ui.lerpDouble(1.0, peakScale, p)!,
        opacity: ui.lerpDouble(1.0, 0.92, p)!,
        isBehindCenter: false,
      );
    } else {
      final double p = Curves.easeInOutCubic.transform(
        (t - split) / (1.0 - split),
      );
      return (
        dx: ui.lerpDouble(peakDx, restDx, p)!,
        dy: ui.lerpDouble(peakDy, _sideRestDy, p)!,
        angle: ui.lerpDouble(peakAngle, restAngle, p)!,
        scale: ui.lerpDouble(peakScale, _sideRestScale, p)!,
        opacity: ui.lerpDouble(0.92, _sideRestOpacity, p)!,
        isBehindCenter: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final savedIds = ref.watch(savedLookbookProvider);
    final likedIds = ref.watch(likedExploreProvider);
    final _DiscoverCardItem current = _cards[_currentIndex];
    final _DiscoverCardItem next = _cards[(_currentIndex + 1) % _cards.length];

    final bool isSaved = savedIds.contains(current.sample.id);
    final bool canUndo = _lastAction != null;
    final int shelfTotalCount =
        savedIds.length + likedIds.length + _maybeLaterIds.length;

    final double dragProgressX = (_dragDx / 150.0).clamp(-1.0, 1.0);
    final double dragProgressY = (_dragDy / 140.0).clamp(-1.0, 1.0);

    final double dragLeftStrength = (-dragProgressX).clamp(0.0, 1.0);
    final double dragRightStrength = dragProgressX.clamp(0.0, 1.0);
    final double downGlowStrength = dragProgressY.clamp(0.0, 1.0);
    final double upPullProgress = (-_dragDy / 170.0).clamp(0.0, 1.0);

    // Live cloth vacuum progress pulls the card deeply into the Save button as you swipe down.
    final bool showLiveClothWarp =
        _isLiveDownDragging &&
        !_isVacuuming &&
        _vacuumImage != null &&
        _dragDy > 3.0;
    final double liveVacuumT = showLiveClothWarp
        ? (_dragDy / 175.0).clamp(0.0, 0.84)
        : 0.0;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: StudioBackdrop(
        child: SafeArea(
          bottom: false,
          child: StudioContentFrame(
            child: AnimatedBuilder(
              animation: Listenable.merge([
                _tuckController,
                _dislikeBtnController,
                _likeBtnController,
              ]),
              builder: (context, _) {
                final double tuckT = _tuckController.value;
                final bool isTuckingLeft =
                    _tuckingAction == _DiscoverActionKind.dislike;
                final bool isTuckingRight =
                    _tuckingAction == _DiscoverActionKind.like;

                // Liquid wave fill ONLY runs on drag/swipe (NEVER on quick tap or Undo!).
                double leftFillLevel = dragLeftStrength;
                if (isTuckingLeft && _tuckTriggeredByDrag) {
                  leftFillLevel = tuckT < 0.32
                      ? ui.lerpDouble(_tuckStartFill, 1.0, tuckT / 0.32)!
                      : (1.0 - ((tuckT - 0.32) / 0.68)).clamp(0.0, 1.0);
                }

                double rightFillLevel = dragRightStrength;
                if (isTuckingRight && _tuckTriggeredByDrag) {
                  rightFillLevel = tuckT < 0.32
                      ? ui.lerpDouble(_tuckStartFill, 1.0, tuckT / 0.32)!
                      : (1.0 - ((tuckT - 0.32) / 0.68)).clamp(0.0, 1.0);
                }

                final double leftEdgeGlow =
                    (isTuckingLeft && _tuckTriggeredByDrag)
                    ? (1.0 - tuckT).clamp(0.0, 1.0) * 0.85
                    : dragLeftStrength;
                final double rightEdgeGlow =
                    (isTuckingRight && _tuckTriggeredByDrag)
                    ? (1.0 - tuckT).clamp(0.0, 1.0) * 0.85
                    : dragRightStrength;

                final double screenW = MediaQuery.sizeOf(context).width;
                final double dragDistance = math.sqrt(
                  _dragDx * _dragDx + _dragDy * _dragDy,
                );
                final double revealProgress = math.max(
                  math.max(
                    _tuckingAction != null
                        ? (tuckT / 0.55).clamp(0.0, 1.0)
                        : (dragDistance / (screenW * 0.60)).clamp(0.0, 1.0),
                    _isVacuuming ? _saveVacuumController.value : liveVacuumT,
                  ),
                  _isFlyingToMenu ? _skipFlightController.value : 0.0,
                );

                return Stack(
                  key: _stageStackKey,
                  clipBehavior: Clip.none,
                  children: [
                    // Left pure SCARLET RED edge glow (clean gradient only, no secondary badge).
                    if (leftEdgeGlow > 0.01)
                      Positioned(
                        left: 0,
                        top: 0,
                        bottom: 0,
                        width: 118,
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                                colors: [
                                  _dislikeScarlet.withValues(
                                    alpha: 0.62 * leftEdgeGlow,
                                  ),
                                  _dislikeScarlet.withValues(
                                    alpha: 0.22 * leftEdgeGlow,
                                  ),
                                  Colors.transparent,
                                ],
                                stops: const [0.0, 0.42, 1.0],
                              ),
                            ),
                          ),
                        ),
                      ),

                    // Right vibrant MAGENTA-PINK edge glow (clean gradient only, no secondary badge).
                    if (rightEdgeGlow > 0.01)
                      Positioned(
                        right: 0,
                        top: 0,
                        bottom: 0,
                        width: 118,
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.centerRight,
                                end: Alignment.centerLeft,
                                colors: [
                                  _loveMagentaPink.withValues(
                                    alpha: 0.58 * rightEdgeGlow,
                                  ),
                                  _loveMagentaPink.withValues(
                                    alpha: 0.20 * rightEdgeGlow,
                                  ),
                                  Colors.transparent,
                                ],
                                stops: const [0.0, 0.42, 1.0],
                              ),
                            ),
                          ),
                        ),
                      ),

                    // Vibrant GOLDEN-YELLOW bottom edge glow anchored cleanly to bottom: 0
                    // so it hugs right into the upper edge of the white navbar container (zero cutoff!).
                    if (downGlowStrength > 0.02 || _isVacuuming)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        height: 235,
                        child: IgnorePointer(
                          child: AnimatedBuilder(
                            animation: _saveVacuumController,
                            builder: (context, _) {
                              final double glowIntensity = _isVacuuming
                                  ? math.sin(
                                          _saveVacuumController.value * math.pi,
                                        ) *
                                        0.95
                                  : downGlowStrength;
                              if (glowIntensity <= 0.01) {
                                return const SizedBox.shrink();
                              }
                              return DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: RadialGradient(
                                    center: const Alignment(0.0, 0.72),
                                    radius: 1.08,
                                    colors: [
                                      _saveYellowGlow.withValues(
                                        alpha: 0.80 * glowIntensity,
                                      ),
                                      _saveYellow.withValues(
                                        alpha: 0.44 * glowIntensity,
                                      ),
                                      _saveYellow.withValues(
                                        alpha: 0.14 * glowIntensity,
                                      ),
                                      Colors.transparent,
                                    ],
                                    stops: const [0.0, 0.36, 0.68, 1.0],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),

                    Padding(
                      padding: const EdgeInsets.only(
                        top: AppTheme.space16,
                        bottom: AppTheme.floatingNavBottomClearance + 14,
                      ),
                      child: Column(
                        children: [
                          // Fixed-height header: Discover + Quiet Undo + Top-Right Burger Menu.
                          SizedBox(
                            height: 64,
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(22, 0, 16, 12),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Discover',
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineSmall
                                          ?.copyWith(
                                            fontSize: 26,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: -0.6,
                                            color: AppColors.textPrimary,
                                          ),
                                    ),
                                  ),
                                  Semantics(
                                    button: true,
                                    enabled: canUndo,
                                    label: 'Undo most recent card action',
                                    child: Tooltip(
                                      message: 'Undo last action',
                                      child: SpringPressable(
                                        key: const Key('discover_undo_button'),
                                        pressedScale: 0.90,
                                        onTap: canUndo ? _onUndoPressed : null,
                                        child: AnimatedOpacity(
                                          duration: const Duration(
                                            milliseconds: 180,
                                          ),
                                          opacity: canUndo ? 1.0 : 0.34,
                                          child: SizedBox(
                                            width: AppTheme.minTouchTarget,
                                            height: AppTheme.minTouchTarget,
                                            child: Center(
                                              child: Container(
                                                width: 40,
                                                height: 40,
                                                decoration: BoxDecoration(
                                                  color: AppColors.surface,
                                                  shape: BoxShape.circle,
                                                  border: Border.all(
                                                    color: AppColors
                                                        .studioBorder
                                                        .withValues(
                                                          alpha: 0.85,
                                                        ),
                                                  ),
                                                  boxShadow: [
                                                    BoxShadow(
                                                      color: Colors.black
                                                          .withValues(
                                                            alpha: 0.04,
                                                          ),
                                                      blurRadius: 10,
                                                      offset: const Offset(
                                                        0,
                                                        3,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                child: const Icon(
                                                  Icons.undo_rounded,
                                                  size: 20,
                                                  color: AppColors.textPrimary,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  SizedBox(
                                    width: AppTheme.minTouchTarget,
                                    height: AppTheme.minTouchTarget,
                                    child: AnimatedBuilder(
                                      animation: _burgerCatchController,
                                      builder: (context, child) {
                                        final double c =
                                            _burgerCatchController.value;
                                        final double catchPop =
                                            c > 0.0 && c < 1.0
                                            ? 1.0 +
                                                  math.sin(c * math.pi) *
                                                      0.24 *
                                                      (1.0 - c * 0.25)
                                            : 1.0;
                                        final double dragPull =
                                            1.0 + (upPullProgress * 0.12);
                                        return CustomPaint(
                                          painter: c > 0.01 && c < 0.98
                                              ? _CenteredPulseRingPainter(
                                                  progress: c,
                                                  baseRadius: 20,
                                                  maxExtraRadius: 14,
                                                  color: AppColors.primary,
                                                )
                                              : null,
                                          child: Transform.scale(
                                            scale: catchPop * dragPull,
                                            child: child,
                                          ),
                                        );
                                      },
                                      child: Semantics(
                                        button: true,
                                        label: 'Open Discover shelf menu',
                                        child: SpringPressable(
                                          key: const Key(
                                            'discover_burger_menu_button',
                                          ),
                                          pressedScale: 0.90,
                                          onTap: _openDiscoverShelfSheet,
                                          child: SizedBox(
                                            key: _burgerMenuKey,
                                            width: AppTheme.minTouchTarget,
                                            height: AppTheme.minTouchTarget,
                                            child: Center(
                                              child: Stack(
                                                clipBehavior: Clip.none,
                                                children: [
                                                  Container(
                                                    width: 40,
                                                    height: 40,
                                                    decoration: BoxDecoration(
                                                      color: AppColors.surface,
                                                      shape: BoxShape.circle,
                                                      border: Border.all(
                                                        color: AppColors
                                                            .studioBorder
                                                            .withValues(
                                                              alpha: 0.85,
                                                            ),
                                                      ),
                                                      boxShadow: [
                                                        BoxShadow(
                                                          color: Colors.black
                                                              .withValues(
                                                                alpha: 0.04,
                                                              ),
                                                          blurRadius: 10,
                                                          offset: const Offset(
                                                            0,
                                                            3,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                    child: const Center(
                                                      child: StudioActionIcon(
                                                        type:
                                                            StudioActionIconType
                                                                .burgerMenu,
                                                        color: AppColors
                                                            .textPrimary,
                                                        size: 19,
                                                        strokeWidth: 1.85,
                                                      ),
                                                    ),
                                                  ),
                                                  if (shelfTotalCount > 0)
                                                    Positioned(
                                                      top: -2,
                                                      right: -2,
                                                      child: Container(
                                                        constraints:
                                                            const BoxConstraints(
                                                              minWidth: 17,
                                                              minHeight: 17,
                                                            ),
                                                        padding:
                                                            const EdgeInsets.symmetric(
                                                              horizontal: 4,
                                                            ),
                                                        decoration: BoxDecoration(
                                                          color:
                                                              AppColors.primary,
                                                          borderRadius:
                                                              BorderRadius.circular(
                                                                9,
                                                              ),
                                                          border: Border.all(
                                                            color: AppColors
                                                                .background,
                                                            width: 1.5,
                                                          ),
                                                        ),
                                                        child: Center(
                                                          child: Text(
                                                            '$shelfTotalCount',
                                                            style:
                                                                const TextStyle(
                                                                  color: Colors
                                                                      .white,
                                                                  fontSize: 9.5,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w800,
                                                                  height: 1.0,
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
                                  ),
                                ],
                              ),
                            ),
                          ),

                          // Card deck: wrapped in a full-width pointer guard so swiping anywhere in
                          // the card zone NEVER accidentally triggers a tab page transition, while
                          // swiping the header or bottom dock still switches tabs cleanly.
                          Expanded(
                            child: Listener(
                              behavior: HitTestBehavior.translucent,
                              onPointerDown: _onCardDeckPointerDown,
                              onPointerUp: _onCardDeckPointerEnd,
                              onPointerCancel: _onCardDeckPointerEnd,
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  final double cardWidth = math.min(
                                    constraints.maxWidth - 68,
                                    348.0,
                                  );

                                  final tuckPose = _tuckingAction != null
                                      ? _computeTuckPose(cardWidth, tuckT)
                                      : null;

                                  final bool exitingIsBehind =
                                      tuckPose != null &&
                                      tuckPose.isBehindCenter;

                                  // Left resting side stack (last Disliked card) — subtle outward slant & airy gap.
                                  Widget? buildLeftRestCard() {
                                    if (_lastDislikedCard == null) return null;
                                    final double fadeOutOld =
                                        (isTuckingLeft && exitingIsBehind)
                                        ? (1.0 - ((tuckT - 0.50) / 0.50)).clamp(
                                            0.0,
                                            1.0,
                                          )
                                        : 1.0;
                                    return Positioned(
                                      top: 0,
                                      bottom: 0,
                                      width: cardWidth,
                                      child: IgnorePointer(
                                        child: Transform.translate(
                                          offset: Offset(
                                            -cardWidth * _sideOffsetFactor,
                                            _sideRestDy,
                                          ),
                                          child: Transform.rotate(
                                            alignment: Alignment.center,
                                            angle: -_sideRestAngle,
                                            child: Transform.scale(
                                              alignment: Alignment.center,
                                              scale: _sideRestScale,
                                              child: Opacity(
                                                opacity:
                                                    _sideRestOpacity *
                                                    fadeOutOld,
                                                child: _DiscoverCardSurface(
                                                  key: ValueKey<String>(
                                                    'left_${_lastDislikedCard!.id}',
                                                  ),
                                                  card: _lastDislikedCard!,
                                                  showingReference: false,
                                                  showControls: false,
                                                  castOwnShadow: false,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  }

                                  // Right resting side stack (last Loved card) — mirror geometry.
                                  Widget? buildRightRestCard() {
                                    if (_lastLovedCard == null) return null;
                                    final double fadeOutOld =
                                        (isTuckingRight && exitingIsBehind)
                                        ? (1.0 - ((tuckT - 0.50) / 0.50)).clamp(
                                            0.0,
                                            1.0,
                                          )
                                        : 1.0;
                                    return Positioned(
                                      top: 0,
                                      bottom: 0,
                                      width: cardWidth,
                                      child: IgnorePointer(
                                        child: Transform.translate(
                                          offset: Offset(
                                            cardWidth * _sideOffsetFactor,
                                            _sideRestDy,
                                          ),
                                          child: Transform.rotate(
                                            alignment: Alignment.center,
                                            angle: _sideRestAngle,
                                            child: Transform.scale(
                                              alignment: Alignment.center,
                                              scale: _sideRestScale,
                                              child: Opacity(
                                                opacity:
                                                    _sideRestOpacity *
                                                    fadeOutOld,
                                                child: _DiscoverCardSurface(
                                                  key: ValueKey<String>(
                                                    'right_${_lastLovedCard!.id}',
                                                  ),
                                                  card: _lastLovedCard!,
                                                  showingReference: false,
                                                  showControls: false,
                                                  castOwnShadow: false,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  }

                                  // Active foreground card:
                                  // - Uses `_undoCurrentOffset` during Undo (zero edge/fill triggers).
                                  // - Live Swipe Up gently tilts (`+0.16 rad`), shifts slightly toward
                                  //   the burger menu, and scales down (`1.0 -> 0.78`) as you pull up!
                                  // - Live Swipe Down hides cleanly via Opacity(0) while `_SilkClothVacuumPainter`
                                  //   renders the real-time cloth suction right under your finger!
                                  Widget buildCurrentCard() {
                                    final double easedUp = Curves.easeOutQuad
                                        .transform(upPullProgress);
                                    // Bounded convergence toward the top-right Burger Menu:
                                    // tilts cleanly (+24 deg), shrinks (1.0 -> 0.42), and NEVER
                                    // passes off the top edge of the screen!
                                    final double upShiftX =
                                        _liveToMenuDelta.dx * 0.72 * easedUp;
                                    final double upShiftY =
                                        _liveToMenuDelta.dy * 0.65 * easedUp;
                                    final double upTilt = 0.42 * easedUp;
                                    final double upScale = ui.lerpDouble(
                                      1.0,
                                      0.42,
                                      easedUp,
                                    )!;

                                    final bool isPullingUp =
                                        upPullProgress > 0.005;
                                    final double dx =
                                        tuckPose?.dx ??
                                        (_dragDx +
                                            (isPullingUp ? upShiftX : 0.0) +
                                            _undoCurrentOffset.dx);
                                    final double dy =
                                        tuckPose?.dy ??
                                        ((isPullingUp ? upShiftY : _dragDy) +
                                            _undoCurrentOffset.dy);
                                    final double angle =
                                        tuckPose?.angle ??
                                        (dragProgressX * 0.11 + upTilt);
                                    final double scale =
                                        tuckPose?.scale ?? upScale;
                                    final double upFadeT =
                                        ((easedUp - 0.30) / 0.70).clamp(
                                          0.0,
                                          1.0,
                                        );
                                    final double upOpacity = ui.lerpDouble(
                                      1.0,
                                      0.28,
                                      upFadeT,
                                    )!;
                                    final double cardOpacity =
                                        tuckPose?.opacity ?? upOpacity;

                                    final bool hideFlatCard =
                                        _isVacuuming ||
                                        _isFlyingToMenu ||
                                        showLiveClothWarp;

                                    return Positioned(
                                      top: 0,
                                      bottom: 0,
                                      width: cardWidth,
                                      child: GestureDetector(
                                        key: _cardContainerKey,
                                        behavior: HitTestBehavior.opaque,
                                        onHorizontalDragUpdate:
                                            _onHorizontalDragUpdate,
                                        onHorizontalDragEnd:
                                            _onHorizontalDragEnd,
                                        onVerticalDragStart:
                                            _onVerticalDragStart,
                                        onVerticalDragUpdate:
                                            _onVerticalDragUpdate,
                                        onVerticalDragEnd: _onVerticalDragEnd,
                                        onDoubleTap: () =>
                                            _triggerHorizontalAction(
                                              isLike: true,
                                              fromDrag: false,
                                            ),
                                        child: Opacity(
                                          opacity: hideFlatCard ? 0.0 : 1.0,
                                          child: Transform.translate(
                                            offset: Offset(dx, dy),
                                            child: Transform.rotate(
                                              alignment: Alignment.center,
                                              angle: angle,
                                              child: Transform.scale(
                                                alignment: Alignment.center,
                                                scale: scale,
                                                child: Opacity(
                                                  opacity: cardOpacity,
                                                  child: _DiscoverCardSurface(
                                                    key: ValueKey<String>(
                                                      'card_${current.id}',
                                                    ),
                                                    card: current,
                                                    showingReference:
                                                        _showingReference,
                                                    showControls:
                                                        !exitingIsBehind,
                                                    castOwnShadow:
                                                        !exitingIsBehind &&
                                                        (dragDistance > 2.0 ||
                                                            _tuckingAction !=
                                                                null),
                                                    captureBoundaryKey:
                                                        _cardBoundaryKey,
                                                    leftEdgeGlow:
                                                        exitingIsBehind
                                                        ? 0.0
                                                        : leftEdgeGlow,
                                                    rightEdgeGlow:
                                                        exitingIsBehind
                                                        ? 0.0
                                                        : rightEdgeGlow,
                                                    bottomEdgeGlow:
                                                        downGlowStrength,
                                                    onToggleReference: () {
                                                      HapticFeedback.selectionClick();
                                                      _disposeLiveSnapshot();
                                                      setState(() {
                                                        _showingReference =
                                                            !_showingReference;
                                                      });
                                                    },
                                                    onTryReference: () =>
                                                        _openInCamera(
                                                          current.sample,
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

                                  // Permanent stationary center shadow plate: keeps the exact same smooth
                                  // bilateral + bottom shadow locked behind the center card across EVERY
                                  // swipe, tap, Save vacuum, and Swipe-Up flight (never disappears!).
                                  final Widget centerShadowPlate = Positioned(
                                    top: 0,
                                    bottom: 0,
                                    width: cardWidth,
                                    child: IgnorePointer(
                                      child: Container(
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            28,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withValues(
                                                alpha: 0.22,
                                              ),
                                              blurRadius: 26,
                                              spreadRadius: 1,
                                              offset: const Offset(-12, 4),
                                            ),
                                            BoxShadow(
                                              color: Colors.black.withValues(
                                                alpha: 0.22,
                                              ),
                                              blurRadius: 26,
                                              spreadRadius: 1,
                                              offset: const Offset(12, 4),
                                            ),
                                            BoxShadow(
                                              color: AppColors.textPrimary
                                                  .withValues(alpha: 0.18),
                                              blurRadius: 26,
                                              offset: const Offset(0, 12),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );

                                  // Backing card (`next`): ALWAYS full 1.0 scale, 0 offset, fully ready!
                                  final Widget nextCardWidget = Positioned(
                                    top: 0,
                                    bottom: 0,
                                    width: cardWidth,
                                    child: IgnorePointer(
                                      child: _DiscoverCardSurface(
                                        key: ValueKey<String>(
                                          'card_${next.id}',
                                        ),
                                        card: next,
                                        showingReference: false,
                                        showControls: true,
                                        castOwnShadow: false,
                                        backingDimOpacity:
                                            0.10 * (1.0 - revealProgress),
                                      ),
                                    ),
                                  );

                                  final Widget? leftRest = buildLeftRestCard();
                                  final Widget? rightRest =
                                      buildRightRestCard();
                                  final Widget currentCardWidget =
                                      buildCurrentCard();

                                  return Stack(
                                    alignment: Alignment.center,
                                    clipBehavior: Clip.none,
                                    children: [
                                      ?leftRest,
                                      ?rightRest,
                                      if (exitingIsBehind) ...[
                                        currentCardWidget,
                                        centerShadowPlate,
                                        nextCardWidget,
                                      ] else ...[
                                        centerShadowPlate,
                                        nextCardWidget,
                                        currentCardWidget,
                                      ],
                                      if (_centerReactionKind != null)
                                        IgnorePointer(
                                          child: AnimatedBuilder(
                                            animation:
                                                _centerReactionController,
                                            builder: (context, _) {
                                              return _StationaryCenterReaction(
                                                kind: _centerReactionKind!,
                                                progress:
                                                    _centerReactionController
                                                        .value,
                                                scarlet: _dislikeScarlet,
                                                magentaPink: _loveMagentaPink,
                                              );
                                            },
                                          ),
                                        ),
                                    ],
                                  );
                                },
                              ),
                            ),
                          ),

                          const SizedBox(height: 18),

                          // Strictly fixed-height bottom dock (68dp):
                          // Left: X (liquid wave on drag ONLY, clean nudge & centered pulse on tap)
                          // Center: Main Save button (yellow on live swipe-down / vacuum + grow-pop)
                          // Right: Heart (liquid wave on drag ONLY, clean nudge & centered pulse on tap)
                          SizedBox(
                            height: 68,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                // Left: X (Dislike)
                                Builder(
                                  builder: (context) {
                                    final double v =
                                        _dislikeBtnController.value;
                                    final double nudgeLeft = v > 0.0 && v < 1.0
                                        ? -math.sin(v * math.pi) * 5.5
                                        : -(dragLeftStrength * 4.0);
                                    final double scale = v > 0.0 && v < 1.0
                                        ? 1.0 + math.sin(v * math.pi) * 0.07
                                        : 1.0 + (dragLeftStrength * 0.06);

                                    return Transform.translate(
                                      offset: Offset(nudgeLeft, 0),
                                      child: SizedBox(
                                        width: 56,
                                        height: 56,
                                        child: CustomPaint(
                                          painter: v > 0.01 && v < 0.98
                                              ? _CenteredPulseRingPainter(
                                                  progress: v,
                                                  baseRadius: 28,
                                                  maxExtraRadius: 16,
                                                  color: _dislikeScarlet,
                                                )
                                              : null,
                                          child: Transform.scale(
                                            scale: scale,
                                            child: _LiquidWaveCircleButton(
                                              key: const Key(
                                                'discover_pass_button',
                                              ),
                                              size: 56,
                                              label: 'Dislike recreation',
                                              fillColor: _dislikeScarlet,
                                              fillLevel: leftFillLevel,
                                              wavePhase: _wavePhaseController,
                                              iconType:
                                                  StudioActionIconType.closeX,
                                              iconSize: 22,
                                              filledIconWhenSubmerged: false,
                                              onTap: () =>
                                                  _triggerHorizontalAction(
                                                    isLike: false,
                                                    fromDrag: false,
                                                  ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),

                                const SizedBox(width: 22),

                                // Center MAIN button: Save (Bookmark)
                                SizedBox(
                                  width: 64,
                                  height: 64,
                                  child: AnimatedBuilder(
                                    animation: Listenable.merge([
                                      _saveVacuumController,
                                      _savePopController,
                                    ]),
                                    builder: (context, _) {
                                      final double vac =
                                          _saveVacuumController.value;
                                      final double pop =
                                          _savePopController.value;

                                      double scale =
                                          1.0 + (downGlowStrength * 0.14);
                                      if (pop > 0.0 && pop < 1.0) {
                                        scale =
                                            1.0 +
                                            math.sin(pop * math.pi) *
                                                0.26 *
                                                (1.0 - pop * 0.25);
                                      } else if (_isVacuuming) {
                                        scale =
                                            1.0 +
                                            math.sin(vac * math.pi) * 0.06;
                                      }

                                      final bool isYellow =
                                          _isVacuuming ||
                                          showLiveClothWarp ||
                                          (pop > 0.0 && pop < 1.0) ||
                                          isSaved;

                                      return CustomPaint(
                                        painter: pop > 0.01 && pop < 0.99
                                            ? _CenteredPulseRingPainter(
                                                progress: pop,
                                                baseRadius: 32,
                                                maxExtraRadius: 18,
                                                color: _saveYellow,
                                              )
                                            : (_isVacuuming
                                                  ? _CenteredPulseRingPainter(
                                                      progress: 1.0 - vac,
                                                      baseRadius: 34,
                                                      maxExtraRadius: 14,
                                                      color: _saveYellow,
                                                    )
                                                  : null),
                                        child: Transform.scale(
                                          scale: scale,
                                          child: Container(
                                            key: _saveButtonKey,
                                            child: _DeckCircleButton(
                                              key: const Key(
                                                'discover_save_button',
                                              ),
                                              size: 64,
                                              backgroundColor:
                                                  AppColors.textPrimary,
                                              elevatedShadow: true,
                                              label:
                                                  'Save recreation reference',
                                              onTap: () =>
                                                  _triggerSaveAction(current),
                                              child: StudioActionIcon(
                                                type: StudioActionIconType
                                                    .bookmark,
                                                color: isYellow
                                                    ? _saveYellow
                                                    : Colors.white,
                                                isFilled: isYellow,
                                                size: 26,
                                                strokeWidth: 1.9,
                                              ),
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),

                                const SizedBox(width: 22),

                                // Right: Heart (Love)
                                Builder(
                                  builder: (context) {
                                    final double v = _likeBtnController.value;
                                    final double nudgeRight = v > 0.0 && v < 1.0
                                        ? math.sin(v * math.pi) * 5.5
                                        : (dragRightStrength * 4.0);
                                    final double scale = v > 0.0 && v < 1.0
                                        ? 1.0 + math.sin(v * math.pi) * 0.09
                                        : 1.0 + (dragRightStrength * 0.06);

                                    return Transform.translate(
                                      offset: Offset(nudgeRight, 0),
                                      child: SizedBox(
                                        width: 56,
                                        height: 56,
                                        child: CustomPaint(
                                          painter: v > 0.01 && v < 0.98
                                              ? _CenteredPulseRingPainter(
                                                  progress: v,
                                                  baseRadius: 28,
                                                  maxExtraRadius: 16,
                                                  color: _loveMagentaPink,
                                                )
                                              : null,
                                          child: Transform.scale(
                                            scale: scale,
                                            child: _LiquidWaveCircleButton(
                                              key: const Key(
                                                'discover_like_button',
                                              ),
                                              size: 56,
                                              label: 'Like recreation',
                                              fillColor: _loveMagentaPink,
                                              fillLevel: rightFillLevel,
                                              wavePhase: _wavePhaseController,
                                              iconType:
                                                  StudioActionIconType.heart,
                                              iconSize: 23,
                                              filledIconWhenSubmerged: true,
                                              onTap: () =>
                                                  _triggerHorizontalAction(
                                                    isLike: true,
                                                    fromDrag: false,
                                                  ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Continuous GPU silk cloth-vacuum warp overlay:
                    // renders LIVE as soon as user starts swiping down AND completes on release or tap!
                    if ((_isVacuuming || showLiveClothWarp) &&
                        _vacuumImage != null)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: AnimatedBuilder(
                            animation: _saveVacuumController,
                            builder: (context, _) {
                              final double meshProgress = _isVacuuming
                                  ? _saveVacuumController.value
                                  : liveVacuumT;
                              return CustomPaint(
                                painter: _SilkClothVacuumPainter(
                                  image: _vacuumImage!,
                                  startRect: _vacuumStartRect,
                                  targetCenter: _vacuumTargetCenter,
                                  progress: meshProgress,
                                  isFullCardSnapshot: _vacuumImageIsFullCard,
                                ),
                              );
                            },
                          ),
                        ),
                      ),

                    // Dedicated Swipe-Up Curved Banked-Flight Overlay into top-right Burger Menu
                    // (starts seamlessly from the exact live swipe-up center, scale & tilt!).
                    if (_isFlyingToMenu && _flyingAssetPath != null)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: AnimatedBuilder(
                            animation: _skipFlightController,
                            builder: (context, _) {
                              final double t = Curves.easeInOutCubic.transform(
                                _skipFlightController.value,
                              );
                              final Offset p0 = _flyStartCenter;
                              final Offset p2 = _flyTargetCenter;
                              final Offset p1 = Offset(
                                ui.lerpDouble(p0.dx, p2.dx, 0.35)!,
                                math.min(p0.dy, p2.dy) - 65.0,
                              );

                              final double oneMinusT = 1.0 - t;
                              final Offset pos = Offset(
                                oneMinusT * oneMinusT * p0.dx +
                                    2 * oneMinusT * t * p1.dx +
                                    t * t * p2.dx,
                                oneMinusT * oneMinusT * p0.dy +
                                    2 * oneMinusT * t * p1.dy +
                                    t * t * p2.dy,
                              );

                              final double scale = ui.lerpDouble(
                                _flyStartScale,
                                0.11,
                                Curves.easeInCubic.transform(t),
                              )!;
                              final double tilt = ui.lerpDouble(
                                _flyStartTilt,
                                0.32,
                                math.sin(t * math.pi * 0.65),
                              )!;
                              final double opacity = ui
                                  .lerpDouble(
                                    _flyStartOpacity,
                                    0.0,
                                    Curves.easeInQuad.transform(t),
                                  )!
                                  .clamp(0.0, 1.0);

                              return Stack(
                                children: [
                                  Positioned(
                                    left: pos.dx - _flyStartRect.width / 2,
                                    top: pos.dy - _flyStartRect.height / 2,
                                    width: _flyStartRect.width,
                                    height: _flyStartRect.height,
                                    child: Opacity(
                                      opacity: opacity,
                                      child: Transform.rotate(
                                        angle: tilt,
                                        child: Transform.scale(
                                          scale: scale,
                                          child: Container(
                                            decoration: BoxDecoration(
                                              borderRadius:
                                                  BorderRadius.circular(28),
                                              border: Border.all(
                                                color: Colors.white.withValues(
                                                  alpha: 0.85 * t,
                                                ),
                                                width: 4.0 * t,
                                              ),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: AppColors.textPrimary
                                                      .withValues(alpha: 0.24),
                                                  blurRadius: 24,
                                                  offset: const Offset(0, 10),
                                                ),
                                              ],
                                            ),
                                            child: ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(26),
                                              child: Image.asset(
                                                _flyingAssetPath!,
                                                fit: BoxFit.cover,
                                                cacheWidth: 480,
                                              ),
                                            ),
                                          ),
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
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Paints a mathematically dead-center expanding pulse ring around any circular button
/// with ZERO effect on widget layout size.
class _CenteredPulseRingPainter extends CustomPainter {
  const _CenteredPulseRingPainter({
    required this.progress,
    required this.baseRadius,
    required this.maxExtraRadius,
    required this.color,
  });

  final double progress;
  final double baseRadius;
  final double maxExtraRadius;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = size.center(Offset.zero);
    final double eased = Curves.easeOutCubic.transform(progress);
    final double opacity = (1.0 - eased).clamp(0.0, 1.0) * 0.78;
    if (opacity <= 0.01) return;

    canvas.drawCircle(
      center,
      baseRadius + eased * maxExtraRadius,
      Paint()
        ..color = color.withValues(alpha: opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4 * (1.0 - eased * 0.75),
    );
  }

  @override
  bool shouldRepaint(covariant _CenteredPulseRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.baseRadius != baseRadius;
  }
}

/// Circular action button with an animated dual-wave liquid fill synced strictly to swipe
/// drag intensity, plus seamless waterline-clipped icon inversion (dark -> crisp white).
class _LiquidWaveCircleButton extends StatelessWidget {
  const _LiquidWaveCircleButton({
    super.key,
    required this.size,
    required this.label,
    required this.fillColor,
    required this.fillLevel,
    required this.wavePhase,
    required this.iconType,
    required this.iconSize,
    required this.filledIconWhenSubmerged,
    required this.onTap,
  });

  final double size;
  final String label;
  final Color fillColor;
  final double fillLevel;
  final Animation<double> wavePhase;
  final StudioActionIconType iconType;
  final double iconSize;
  final bool filledIconWhenSubmerged;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final double clampedFill = fillLevel.clamp(0.0, 1.0);

    return Semantics(
      button: true,
      label: label,
      child: SpringPressable(
        pressedScale: 0.90,
        onTap: onTap,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: AppColors.surface,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: clampedFill > 0.08
                    ? fillColor.withValues(alpha: 0.24 * clampedFill)
                    : Colors.black.withValues(alpha: 0.08),
                blurRadius: 14 + (6 * clampedFill),
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: ClipOval(
            child: clampedFill <= 0.004
                ? Center(
                    child: StudioActionIcon(
                      type: iconType,
                      color: AppColors.textPrimary,
                      size: iconSize,
                      strokeWidth: 1.95,
                    ),
                  )
                : AnimatedBuilder(
                    animation: wavePhase,
                    builder: (context, _) {
                      final double phase = wavePhase.value * math.pi * 2.0;
                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          Center(
                            child: StudioActionIcon(
                              type: iconType,
                              color: AppColors.textPrimary,
                              size: iconSize,
                              strokeWidth: 1.95,
                            ),
                          ),
                          CustomPaint(
                            painter: _LiquidBackWavePainter(
                              fillLevel: clampedFill,
                              phase: phase,
                              color: fillColor.withValues(alpha: 0.42),
                            ),
                          ),
                          ClipPath(
                            clipper: _LiquidWaveClipper(
                              fillLevel: clampedFill,
                              phase: phase,
                            ),
                            child: Container(
                              color: fillColor,
                              child: Center(
                                child: StudioActionIcon(
                                  type: iconType,
                                  color: Colors.white,
                                  isFilled: filledIconWhenSubmerged,
                                  size: iconSize,
                                  strokeWidth: 2.15,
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
      ),
    );
  }
}

Path _buildLiquidWavePath(
  Size size, {
  required double fillLevel,
  required double phase,
  required double waveSpeedOffset,
  required double amplitudeScale,
}) {
  final double w = size.width;
  final double h = size.height;

  final double waterY = ui.lerpDouble(h + 4.0, -4.0, fillLevel)!;
  final double amp = math.sin(fillLevel * math.pi) * 4.2 * amplitudeScale;

  final Path path = Path()..moveTo(0, h + 2);
  const int segments = 18;
  for (int i = 0; i <= segments; i++) {
    final double x = (i / segments) * w;
    final double normalizedX = i / segments;
    final double wave =
        math.sin(normalizedX * math.pi * 2.0 + phase + waveSpeedOffset) * amp;
    path.lineTo(x, waterY + wave);
  }
  path
    ..lineTo(w, h + 2)
    ..close();
  return path;
}

class _LiquidWaveClipper extends CustomClipper<Path> {
  const _LiquidWaveClipper({required this.fillLevel, required this.phase});

  final double fillLevel;
  final double phase;

  @override
  Path getClip(Size size) {
    return _buildLiquidWavePath(
      size,
      fillLevel: fillLevel,
      phase: phase,
      waveSpeedOffset: 0.0,
      amplitudeScale: 1.0,
    );
  }

  @override
  bool shouldReclip(covariant _LiquidWaveClipper oldClipper) {
    return oldClipper.fillLevel != fillLevel || oldClipper.phase != phase;
  }
}

class _LiquidBackWavePainter extends CustomPainter {
  const _LiquidBackWavePainter({
    required this.fillLevel,
    required this.phase,
    required this.color,
  });

  final double fillLevel;
  final double phase;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Path backWave = _buildLiquidWavePath(
      size,
      fillLevel: (fillLevel + 0.05).clamp(0.0, 1.0),
      phase: -phase * 0.85,
      waveSpeedOffset: 1.6,
      amplitudeScale: 1.15,
    );
    canvas.drawPath(backWave, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _LiquidBackWavePainter oldDelegate) {
    return oldDelegate.fillLevel != fillLevel ||
        oldDelegate.phase != phase ||
        oldDelegate.color != color;
  }
}

/// Stationary centered linger/outro emblem for Dislike (X) and Love (Heart).
class _StationaryCenterReaction extends StatelessWidget {
  const _StationaryCenterReaction({
    required this.kind,
    required this.progress,
    required this.scarlet,
    required this.magentaPink,
  });

  final _DiscoverActionKind kind;
  final double progress;
  final Color scarlet;
  final Color magentaPink;

  @override
  Widget build(BuildContext context) {
    final bool isLike = kind == _DiscoverActionKind.like;
    final Color accent = isLike ? magentaPink : scarlet;

    final double scale;
    final double opacity;
    if (progress < 0.20) {
      final double p = progress / 0.20;
      scale = 0.62 + Curves.easeOutBack.transform(p) * 0.38;
      opacity = (p * 1.5).clamp(0.0, 1.0);
    } else if (progress < 0.68) {
      scale = 1.0;
      opacity = 1.0;
    } else {
      final double p = (progress - 0.68) / 0.32;
      final double eased = Curves.easeOutCubic.transform(p);
      scale = 1.0 - (0.09 * eased);
      opacity = (1.0 - eased).clamp(0.0, 1.0);
    }

    final double ringExpand = Curves.easeOutCubic.transform(
      (progress / 0.72).clamp(0.0, 1.0),
    );
    final double ringOpacity = (1.0 - ringExpand).clamp(0.0, 1.0) * 0.52;

    return Stack(
      alignment: Alignment.center,
      children: [
        if (ringOpacity > 0.01)
          Container(
            width: 78 + (ringExpand * 72),
            height: 78 + (ringExpand * 72),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: accent.withValues(alpha: ringOpacity),
                width: 2.2 * (1.0 - ringExpand),
              ),
            ),
          ),
        Opacity(
          opacity: opacity,
          child: Transform.scale(
            scale: scale,
            child: Container(
              width: 78,
              height: 78,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.92),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.38),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Center(
                child: StudioActionIcon(
                  type: isLike
                      ? StudioActionIconType.heart
                      : StudioActionIconType.closeX,
                  color: Colors.white,
                  isFilled: isLike,
                  size: 34,
                  strokeWidth: 2.6,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Hardware-accelerated continuous triangle-mesh (`Canvas.drawVertices`) cloth
/// vacuum warp into the center Save button.
class _SilkClothVacuumPainter extends CustomPainter {
  const _SilkClothVacuumPainter({
    required this.image,
    required this.startRect,
    required this.targetCenter,
    required this.progress,
    required this.isFullCardSnapshot,
  });

  final ui.Image image;
  final Rect startRect;
  final Offset targetCenter;
  final double progress;
  final bool isFullCardSnapshot;

  static const int _cols = 14;
  static const int _rows = 24;

  @override
  void paint(Canvas canvas, Size size) {
    // Direct linear-to-cubic suction response so dragging down visibly pulls
    // the entire rounded card (with thumbnail, camera icon, name & pills) into the Save button.
    final double t = ui.lerpDouble(
      progress,
      Curves.easeInOutCubic.transform(progress),
      0.45,
    )!;
    final double imgW = image.width.toDouble();
    final double imgH = image.height.toDouble();

    Rect srcBounds;
    if (isFullCardSnapshot) {
      // Full RepaintBoundary snapshot already matches the exact rounded card aspect & corners!
      srcBounds = Rect.fromLTWH(0, 0, imgW, imgH);
    } else {
      final double rectAspect = startRect.width / startRect.height;
      final double imgAspect = imgW / imgH;
      if (imgAspect > rectAspect) {
        final double cropW = imgH * rectAspect;
        srcBounds = Rect.fromLTWH((imgW - cropW) / 2, 0, cropW, imgH);
      } else {
        final double cropH = imgW / rectAspect;
        srcBounds = Rect.fromLTWH(0, (imgH - cropH) / 2, imgW, cropH);
      }
    }

    final int stride = _cols + 1;
    final int vertexCount = stride * (_rows + 1);
    final Float32List positions = Float32List(vertexCount * 2);
    final Float32List texCoords = Float32List(vertexCount * 2);
    final Int32List colors = Int32List(vertexCount);

    final double overallAlpha = progress > 0.62
        ? (1.0 - ((progress - 0.62) / 0.38)).clamp(0.0, 1.0)
        : 1.0;

    final double totalDrop = math.max(1.0, targetCenter.dy - startRect.top);
    final double startCx = startRect.center.dx;
    final double dxToTarget = targetCenter.dx - startCx;

    int vIdx = 0;
    int cIdx = 0;
    for (int r = 0; r <= _rows; r++) {
      final double v = r / _rows;

      // Responsive cloth pull: bottom rows enter the Save button right away while
      // upper rows actively slide down behind them instead of hovering in place.
      final double rowDelay = (1.0 - v) * 0.24;
      final double localT = ((t - rowDelay) / (1.0 - rowDelay)).clamp(0.0, 1.0);
      final double dropEase = ui.lerpDouble(
        localT,
        Curves.easeInQuad.transform(localT),
        0.55,
      )!;

      final double baseY = startRect.top + v * startRect.height;
      final double rowY = ui.lerpDouble(baseY, targetCenter.dy, dropEase)!;

      final double funnelDepth = ((rowY - startRect.top) / totalDrop).clamp(
        0.0,
        1.0,
      );
      final double pinch = Curves.easeInOutSine.transform(
        (funnelDepth * 0.48 + localT * 0.72).clamp(0.0, 1.0),
      );

      final double silkWave =
          math.sin(v * math.pi * 2.2 - progress * 8.0) *
          5.5 *
          math.sin(progress * math.pi) *
          (1.0 - localT * 0.85);

      final double widthRatio = ui.lerpDouble(
        1.0,
        0.02,
        math.pow(pinch, 1.20).toDouble(),
      )!;
      final double rowCenterX = startCx + (dxToTarget * pinch) + silkWave;
      final double halfW = (startRect.width * widthRatio) * 0.5;

      // Smoothly dissolve the narrow pinched tail into soft translucent silk so max
      // swipe-down never looks like an opaque rolled stick.
      final double pinchFade = 1.0 - (math.pow(pinch, 1.9).toDouble() * 0.74);
      final double rowAlpha = (pinchFade * overallAlpha).clamp(0.0, 1.0);
      final int rowArgb = Colors.white.withValues(alpha: rowAlpha).toARGB32();

      for (int c = 0; c <= _cols; c++) {
        final double u = c / _cols;
        final double centerBowl =
            math.sin(u * math.pi) *
            14.0 *
            math.sin(localT * math.pi) *
            (1.0 - pinch * 0.5);

        final double px = rowCenterX + (u - 0.5) * 2.0 * halfW;
        final double py = math.min(rowY + centerBowl, targetCenter.dy + 2.0);

        positions[vIdx] = px;
        positions[vIdx + 1] = py;

        texCoords[vIdx] = srcBounds.left + u * srcBounds.width;
        texCoords[vIdx + 1] = srcBounds.top + v * srcBounds.height;
        vIdx += 2;
        colors[cIdx++] = rowArgb;
      }
    }

    final Uint16List indices = Uint16List(_cols * _rows * 6);
    int idx = 0;
    for (int r = 0; r < _rows; r++) {
      for (int c = 0; c < _cols; c++) {
        final int tl = r * stride + c;
        final int tr = tl + 1;
        final int bl = tl + stride;
        final int br = bl + 1;
        indices[idx++] = tl;
        indices[idx++] = tr;
        indices[idx++] = bl;
        indices[idx++] = tr;
        indices[idx++] = br;
        indices[idx++] = bl;
      }
    }

    final ui.Vertices vertices = ui.Vertices.raw(
      VertexMode.triangles,
      positions,
      textureCoordinates: texCoords,
      colors: colors,
      indices: indices,
    );

    final Paint meshPaint = Paint()
      ..shader = ui.ImageShader(
        image,
        TileMode.clamp,
        TileMode.clamp,
        Float64List.fromList(Matrix4.identity().storage),
      )
      ..filterQuality = FilterQuality.medium
      ..isAntiAlias = true;

    canvas.save();
    if (!isFullCardSnapshot && progress < 0.22) {
      final double cornerBlend = 1.0 - (progress / 0.22);
      canvas.clipRRect(
        RRect.fromRectAndRadius(
          startRect.inflate(18.0 * (1.0 - cornerBlend)),
          Radius.circular(28.0 * cornerBlend),
        ),
      );
    }
    canvas.drawVertices(vertices, BlendMode.modulate, meshPaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SilkClothVacuumPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.image != image ||
        oldDelegate.startRect != startRect ||
        oldDelegate.targetCenter != targetCenter ||
        oldDelegate.isFullCardSnapshot != isFullCardSnapshot;
  }
}

class _DiscoverCardSurface extends StatelessWidget {
  const _DiscoverCardSurface({
    super.key,
    required this.card,
    required this.showingReference,
    required this.showControls,
    required this.castOwnShadow,
    this.captureBoundaryKey,
    this.leftEdgeGlow = 0.0,
    this.rightEdgeGlow = 0.0,
    this.bottomEdgeGlow = 0.0,
    this.backingDimOpacity = 0.0,
    this.onToggleReference,
    this.onTryReference,
  });

  final _DiscoverCardItem card;
  final bool showingReference;
  final bool showControls;
  final bool castOwnShadow;
  final GlobalKey? captureBoundaryKey;
  final double leftEdgeGlow;
  final double rightEdgeGlow;
  final double bottomEdgeGlow;
  final double backingDimOpacity;
  final VoidCallback? onToggleReference;
  final VoidCallback? onTryReference;

  static const Color _dislikeScarlet = Color(0xFFE01414);
  static const Color _loveMagentaPink = Color(0xFFFF3EB5);
  static const Color _saveYellow = Color(0xFFFFC400);

  @override
  Widget build(BuildContext context) {
    final Color? activeEdgeColor = leftEdgeGlow > 0.02
        ? _dislikeScarlet.withValues(alpha: 0.78 * leftEdgeGlow)
        : (rightEdgeGlow > 0.02
              ? _loveMagentaPink.withValues(alpha: 0.78 * rightEdgeGlow)
              : (bottomEdgeGlow > 0.02
                    ? _saveYellow.withValues(alpha: 0.72 * bottomEdgeGlow)
                    : null));

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          if (castOwnShadow)
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.18),
              blurRadius: 22,
              offset: const Offset(0, 10),
            ),
          if (activeEdgeColor != null)
            BoxShadow(
              color: activeEdgeColor,
              blurRadius: 28,
              spreadRadius: 1,
              offset: Offset(
                leftEdgeGlow > 0 ? -10 : (rightEdgeGlow > 0 ? 10 : 0),
                bottomEdgeGlow > 0 ? 12 : 0,
              ),
            ),
        ],
      ),
      child: RepaintBoundary(
        key: captureBoundaryKey,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Stack(
            fit: StackFit.expand,
            children: [
              RecreationReferenceStage(
                recreationWidget: Image.asset(
                  card.recreationAsset,
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity,
                  cacheWidth: 960,
                ),
                referenceWidget: Image.asset(
                  card.referenceAsset,
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity,
                  cacheWidth: 960,
                ),
                showingReference: showingReference,
                onToggleReference: onToggleReference ?? () {},
                onTryInCamera: onTryReference ?? () {},
                showControls: showControls,
              ),

              if (leftEdgeGlow > 0.02)
                IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [
                          _dislikeScarlet.withValues(
                            alpha: 0.64 * leftEdgeGlow,
                          ),
                          _dislikeScarlet.withValues(
                            alpha: 0.18 * leftEdgeGlow,
                          ),
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.28, 0.62],
                      ),
                    ),
                  ),
                ),
              if (rightEdgeGlow > 0.02)
                IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerRight,
                        end: Alignment.centerLeft,
                        colors: [
                          _loveMagentaPink.withValues(
                            alpha: 0.60 * rightEdgeGlow,
                          ),
                          _loveMagentaPink.withValues(
                            alpha: 0.16 * rightEdgeGlow,
                          ),
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.28, 0.62],
                      ),
                    ),
                  ),
                ),
              if (bottomEdgeGlow > 0.02)
                IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          _saveYellow.withValues(alpha: 0.50 * bottomEdgeGlow),
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.42],
                      ),
                    ),
                  ),
                ),

              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.22),
                        Colors.black.withValues(alpha: 0.84),
                      ],
                      stops: const [0.44, 0.66, 1.0],
                    ),
                  ),
                ),
              ),

              Positioned(
                left: 18,
                right: 18,
                bottom: 18,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      card.styleTag,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.78),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          padding: const EdgeInsets.all(1.5),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.85),
                              width: 1.3,
                            ),
                          ),
                          child: ClipOval(
                            child: Image.asset(
                              card.creatorAvatarAsset,
                              fit: BoxFit.cover,
                              cacheWidth: 120,
                            ),
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Flexible(
                                child: Text(
                                  card.creatorName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.4,
                                    height: 1.12,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                card.creatorHandle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.72),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      card.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.90),
                        fontSize: 12.5,
                        height: 1.38,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _CardInfoPill(label: card.chipPrimary),
                        _CardInfoPill(label: card.chipSecondary),
                      ],
                    ),
                  ],
                ),
              ),

              if (backingDimOpacity > 0.005)
                IgnorePointer(
                  child: Container(
                    color: Colors.black.withValues(alpha: backingDimOpacity),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShelfMenuTile extends StatelessWidget {
  const _ShelfMenuTile({
    required this.icon,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    required this.count,
    required this.onTap,
  });

  final Widget icon;
  final Color iconBg;
  final String title;
  final String subtitle;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 4),
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: iconBg,
          borderRadius: BorderRadius.circular(13),
        ),
        child: Center(child: icon),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
            decoration: BoxDecoration(
              color: AppColors.surfaceSoft,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '$count',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
        ],
      ),
      onTap: onTap,
    );
  }
}

class _CardInfoPill extends StatelessWidget {
  const _CardInfoPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5.5),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.36),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.22),
          width: 0.8,
        ),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _DeckCircleButton extends StatelessWidget {
  const _DeckCircleButton({
    super.key,
    required this.size,
    required this.backgroundColor,
    required this.label,
    required this.onTap,
    required this.child,
    this.elevatedShadow = false,
  });

  final double size;
  final Color backgroundColor;
  final String label;
  final VoidCallback onTap;
  final Widget child;
  final bool elevatedShadow;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: SpringPressable(
        pressedScale: 0.90,
        onTap: onTap,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: backgroundColor,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(
                  alpha: elevatedShadow ? 0.22 : 0.08,
                ),
                blurRadius: elevatedShadow ? 18 : 14,
                offset: Offset(0, elevatedShadow ? 8 : 5),
              ),
            ],
          ),
          child: Center(child: child),
        ),
      ),
    );
  }
}
