import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/core/widgets/motion_primitives.dart';
import 'package:shotti_app/core/widgets/responsive_studio_bounds.dart';
import 'package:shotti_app/core/widgets/shotti_mascot.dart';
import 'package:shotti_app/core/widgets/shotti_toast.dart';
import 'package:shotti_app/core/widgets/shotti_wordmark.dart';
import 'package:shotti_app/features/auth/presentation/auth_controller.dart';

enum _AuthStep { welcome, signIn, signUp }

/// Full-screen branded authentication flow featuring Shotti's 2D Duolingo-style
/// mascot with live coded sparkles, seamless `ShottiWordmark`, `#F4F4F6`
/// monochrome minimalism, Google Sign-In, email/password auth, and Guest access.
class AuthModalSheet extends ConsumerStatefulWidget {
  const AuthModalSheet({super.key, this.showReplayOnboarding = false});

  final bool showReplayOnboarding;

  static Future<void> show(
    BuildContext context, {
    bool showReplayOnboarding = false,
  }) {
    return Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute<void>(
        builder: (_) =>
            AuthModalSheet(showReplayOnboarding: showReplayOnboarding),
      ),
    );
  }

  @override
  ConsumerState<AuthModalSheet> createState() => _AuthModalSheetState();
}

class _AuthModalSheetState extends ConsumerState<AuthModalSheet>
    with SingleTickerProviderStateMixin {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();

  final _nameFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  late final AnimationController _mascotFloatController;
  _AuthStep _step = _AuthStep.welcome;
  bool _isLoading = false;
  bool _isGoogleLoading = false;
  bool _obscurePassword = true;
  bool _nameTouched = false;
  bool _emailTouched = false;
  bool _passwordTouched = false;
  bool _hasSubmitted = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _mascotFloatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    );
    _nameFocus.addListener(_onNameFocusChange);
    _emailFocus.addListener(_onEmailFocusChange);
    _passwordFocus.addListener(_onPasswordFocusChange);
    _nameController.addListener(_onFieldChanged);
    _emailController.addListener(_onFieldChanged);
    _passwordController.addListener(_onFieldChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !AppMotion.reduceMotion(context)) {
        _mascotFloatController.repeat(reverse: true);
      }
    });
  }

  @override
  void dispose() {
    _mascotFloatController.dispose();
    _nameFocus
      ..removeListener(_onNameFocusChange)
      ..dispose();
    _emailFocus
      ..removeListener(_onEmailFocusChange)
      ..dispose();
    _passwordFocus
      ..removeListener(_onPasswordFocusChange)
      ..dispose();
    _emailController
      ..removeListener(_onFieldChanged)
      ..dispose();
    _passwordController
      ..removeListener(_onFieldChanged)
      ..dispose();
    _nameController
      ..removeListener(_onFieldChanged)
      ..dispose();
    super.dispose();
  }

  void _onNameFocusChange() {
    if (!_nameFocus.hasFocus && _nameController.text.isNotEmpty) {
      setState(() => _nameTouched = true);
    } else {
      setState(() {});
    }
  }

  void _onEmailFocusChange() {
    if (!_emailFocus.hasFocus && _emailController.text.isNotEmpty) {
      setState(() => _emailTouched = true);
    } else {
      setState(() {});
    }
  }

  void _onPasswordFocusChange() {
    if (!_passwordFocus.hasFocus && _passwordController.text.isNotEmpty) {
      setState(() => _passwordTouched = true);
    } else {
      setState(() {});
    }
  }

  void _onFieldChanged() {
    setState(() {
      if (_errorMessage != null) {
        _errorMessage = null;
      }
    });
  }

  String? _validateName(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return 'Enter your name';
    if (trimmed.length < 2) return 'Name must be at least 2 characters';
    return null;
  }

  String? _validateEmail(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return 'Enter your email address';
    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailRegex.hasMatch(trimmed)) {
      return 'Enter a valid email address (e.g. you@example.com)';
    }
    return null;
  }

  String? _validatePassword(String value, {required bool isSignUp}) {
    if (value.isEmpty) {
      return isSignUp ? 'Create a password' : 'Enter your password';
    }
    if (isSignUp) {
      if (value.length < 8) return 'Use at least 8 characters';
      final strength = _PasswordStrength.evaluate(value);
      if (strength.score < 2) {
        return 'Include letters and a number or symbol';
      }
      return null;
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters';
    }
    return null;
  }

  String _friendlyAuthError(Object error) {
    final msg = error.toString().toLowerCase();
    if (msg.contains('invalid-credential') ||
        msg.contains('wrong-password') ||
        msg.contains('user-not-found')) {
      return 'Incorrect email or password. Please check and try again.';
    }
    if (msg.contains('email-already-in-use')) {
      return 'An account already exists with this email.';
    }
    if (msg.contains('network-request-failed')) {
      return 'Network unavailable. Check your connection and try again.';
    }
    if (msg.contains('too-many-requests')) {
      return 'Too many attempts. Please wait a moment before trying again.';
    }
    if (msg.contains('operation-not-allowed')) {
      return 'Enable Google Sign-In in Firebase Console -> Authentication -> Sign-in method.';
    }
    if (msg.contains('missing-client-identifier') ||
        msg.contains('app-not-authorized') ||
        msg.contains('invalid-api-key') ||
        msg.contains('internal-error')) {
      return 'Google Sign-In requires your Android SHA-1 in Firebase Console and an updated google-services.json.';
    }
    if (msg.contains('unauthorized-domain')) {
      return 'Add this domain to Firebase Console -> Authentication -> Authorized domains.';
    }
    if (msg.contains('account-exists-with-different-credential')) {
      return 'An account already exists with this email using a different sign-in method.';
    }
    if (msg.contains('popup-blocked')) {
      return 'Allow sign-in popups in your browser and try again.';
    }
    if (msg.contains('unimplemented')) {
      return 'Google Sign-In is not supported on this device yet. Use email & password.';
    }
    if (msg.contains('offline') || msg.contains('not configured')) {
      return 'Firebase Auth is not initialized. Check your Firebase configuration.';
    }
    final RegExpMatch? codeMatch = RegExp(r'\[([a-z0-9_-]+)\]').firstMatch(msg);
    if (codeMatch != null) {
      return 'Could not complete sign in (${codeMatch.group(1)}). Please try again.';
    }
    return 'Could not complete sign in. Please try again.';
  }

  bool _isCancelledAuthError(Object error) {
    final msg = error.toString().toLowerCase();
    return msg.contains('canceled') ||
        msg.contains('cancelled') ||
        msg.contains('popup_closed') ||
        msg.contains('web-context-canceled');
  }

  Future<void> _submitEmailAuth() async {
    final bool isSignUp = _step == _AuthStep.signUp;
    final String? nameErr = isSignUp
        ? _validateName(_nameController.text)
        : null;
    final String? emailErr = _validateEmail(_emailController.text);
    final String? passErr = _validatePassword(
      _passwordController.text,
      isSignUp: isSignUp,
    );

    setState(() {
      _hasSubmitted = true;
      if (isSignUp) _nameTouched = true;
      _emailTouched = true;
      _passwordTouched = true;
    });

    if (nameErr != null || emailErr != null || passErr != null) {
      HapticFeedback.lightImpact();
      if (nameErr != null) {
        _nameFocus.requestFocus();
      } else if (emailErr != null) {
        _emailFocus.requestFocus();
      } else {
        _passwordFocus.requestFocus();
      }
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final notifier = ref.read(authNotifierProvider.notifier);
      if (isSignUp) {
        await notifier.registerWithEmailPassword(
          email: _emailController.text,
          password: _passwordController.text,
          displayName: _nameController.text,
        );
      } else {
        await notifier.signInWithEmailPassword(
          email: _emailController.text,
          password: _passwordController.text,
        );
      }

      if (mounted) {
        Navigator.of(context).pop();
        ShottiToast.show(
          context,
          message: isSignUp
              ? 'Welcome to Shotti, ${_nameController.text.trim()}'
              : 'Signed in to Shotti',
          type: ShottiToastType.success,
        );
      }
    } catch (e) {
      if (mounted) {
        final msg = _friendlyAuthError(e);
        setState(() {
          _errorMessage = msg;
          _isLoading = false;
        });
        ShottiToast.show(context, message: msg, type: ShottiToastType.error);
      }
    }
  }

  Future<void> _signInWithGoogle() async {
    HapticFeedback.selectionClick();
    setState(() {
      _isGoogleLoading = true;
      _errorMessage = null;
    });

    try {
      final profile = await ref
          .read(authNotifierProvider.notifier)
          .signInWithGoogle();
      if (mounted) {
        Navigator.of(context).pop();
        final name = profile.effectiveName.trim();
        ShottiToast.show(
          context,
          message: name.isNotEmpty
              ? 'Signed in as $name'
              : 'Signed in with Google',
          type: ShottiToastType.success,
        );
      }
    } catch (e) {
      if (!mounted) return;
      if (_isCancelledAuthError(e)) {
        setState(() => _isGoogleLoading = false);
        return;
      }
      final msg = _friendlyAuthError(e);
      setState(() {
        _errorMessage = msg;
        _isGoogleLoading = false;
      });
      ShottiToast.show(context, message: msg, type: ShottiToastType.error);
    }
  }

  Future<void> _continueAsGuest() async {
    HapticFeedback.selectionClick();
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await ref.read(authNotifierProvider.notifier).signInAnonymously();
      if (mounted) {
        Navigator.of(context).pop();
        ShottiToast.show(
          context,
          message: 'Connected as Guest Photographer',
          type: ShottiToastType.success,
        );
      }
    } catch (e) {
      if (mounted) {
        final msg = _friendlyAuthError(e);
        setState(() {
          _errorMessage = msg;
          _isLoading = false;
        });
        ShottiToast.show(context, message: msg, type: ShottiToastType.error);
      }
    }
  }

  void _replayOnboarding() {
    final GoRouter router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.push('/onboarding');
  }

  void _openStep(_AuthStep next) {
    HapticFeedback.selectionClick();
    FocusScope.of(context).unfocus();
    setState(() {
      _step = next;
      _hasSubmitted = false;
      _nameTouched = false;
      _emailTouched = false;
      _passwordTouched = false;
      _errorMessage = null;
    });
  }

  Widget _buildBackOrCloseOrb({
    required IconData icon,
    required String semanticLabel,
    required VoidCallback onTap,
  }) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: SpringPressable(
        pressedScale: 0.92,
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Color(0x142E131B),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 22, color: AppColors.textPrimary),
        ),
      ),
    );
  }

  Widget _buildGoogleButton() {
    final bool busy = _isLoading || _isGoogleLoading;
    return Semantics(
      button: true,
      label: 'Continue with Google',
      child: SpringPressable(
        pressedScale: 0.97,
        onTap: busy ? null : _signInWithGoogle,
        child: Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(999),
            boxShadow: const [
              BoxShadow(
                color: Color(0x12171216),
                blurRadius: 14,
                offset: Offset(0, 5),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: _isGoogleLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: AppColors.obsidian,
                  ),
                )
              : const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _GoogleGMark(size: 20),
                    SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        'Continue with Google',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                          color: AppColors.obsidian,
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildWelcomeStep(BuildContext context) {
    final bool busy = _isLoading || _isGoogleLoading;
    return LayoutBuilder(
      key: const ValueKey<_AuthStep>(_AuthStep.welcome),
      builder: (context, constraints) {
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top bar: Close orb + seamless S-mark Shotti wordmark
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
                  child: Row(
                    children: [
                      _buildBackOrCloseOrb(
                        icon: Icons.close_rounded,
                        semanticLabel: 'Close sign in',
                        onTap: () => Navigator.of(context).pop(),
                      ),
                      const Spacer(),
                      const ShottiWordmark(height: 30),
                      const Spacer(),
                      const SizedBox(width: 44),
                    ],
                  ),
                ),

                // Reference-to-recreation hook + stacked pills
                Padding(
                  padding: const EdgeInsets.fromLTRB(28, 12, 28, 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Reference.\nRecreate. Relive.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.9,
                          height: 1.08,
                          color: AppColors.obsidian,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Turn the shots you save into the ones you actually take.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14.5,
                          height: 1.4,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 24),
                      SpringPressable(
                        pressedScale: 0.97,
                        onTap: busy ? null : () => _openStep(_AuthStep.signUp),
                        child: Container(
                          height: 52,
                          decoration: BoxDecoration(
                            color: AppColors.obsidian,
                            borderRadius: BorderRadius.circular(999),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x26171216),
                                blurRadius: 16,
                                offset: Offset(0, 6),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: const Text(
                            'Sign Up',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 11),
                      SpringPressable(
                        pressedScale: 0.97,
                        onTap: busy ? null : () => _openStep(_AuthStep.signIn),
                        child: Container(
                          height: 52,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(999),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x12171216),
                                blurRadius: 14,
                                offset: Offset(0, 5),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: const Text(
                            'Log In',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                              color: AppColors.obsidian,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 11),
                      _buildGoogleButton(),
                      const SizedBox(height: 12),
                      Center(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: busy ? null : _continueAsGuest,
                          child: const Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            child: Text(
                              'Continue as Guest',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Stationary close-up peeking mascot anchored flush at bottom + coded sparkles
                Align(
                  alignment: Alignment.bottomCenter,
                  child: SizedBox(
                    width: 336,
                    height: 196,
                    child: Stack(
                      alignment: Alignment.bottomCenter,
                      clipBehavior: Clip.none,
                      children: [
                        Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                center: const Alignment(0, 0.25),
                                colors: [
                                  AppColors.mascotGlow.withValues(alpha: 0.24),
                                  AppColors.sunbeam.withValues(alpha: 0.08),
                                  AppColors.mascotGlow.withValues(alpha: 0.0),
                                ],
                                stops: const [0.0, 0.52, 1.0],
                              ),
                            ),
                          ),
                        ),
                        Image.asset(
                          'assets/brand/shotti_mascot_welcome_peek.png',
                          width: 272,
                          height: 196,
                          fit: BoxFit.contain,
                          alignment: Alignment.bottomCenter,
                          cacheWidth: 640,
                          filterQuality: FilterQuality.high,
                        ),
                        const Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          child: Center(child: ShottiCodedSparkles(size: 320)),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAuthFormStep(BuildContext context) {
    final bool isSignUp = _step == _AuthStep.signUp;
    final bool busy = _isLoading || _isGoogleLoading;

    return SingleChildScrollView(
      key: const ValueKey<String>('auth_form_step'),
      padding: const EdgeInsets.only(bottom: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top bar: back orb + seamless Shotti wordmark
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
            child: Row(
              children: [
                _buildBackOrCloseOrb(
                  icon: Icons.arrow_back_rounded,
                  semanticLabel: 'Back to welcome',
                  onTap: () => _openStep(_AuthStep.welcome),
                ),
                const Spacer(),
                const ShottiWordmark(height: 24),
                const Spacer(),
                const SizedBox(width: 44),
              ],
            ),
          ),

          // Close-up winking mascot + coded sparkles cleanly framing outside
          Center(
            child: AnimatedBuilder(
              animation: _mascotFloatController,
              builder: (context, child) {
                final double dy = AppMotion.reduceMotion(context)
                    ? 0.0
                    : math.sin(_mascotFloatController.value * math.pi) * -3.5;
                return Transform.translate(offset: Offset(0, dy), child: child);
              },
              child: SizedBox(
                width: 212,
                height: 122,
                child: Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              AppColors.mascotGlow.withValues(alpha: 0.24),
                              AppColors.sunbeam.withValues(alpha: 0.08),
                              AppColors.mascotGlow.withValues(alpha: 0.0),
                            ],
                            stops: const [0.0, 0.52, 1.0],
                          ),
                        ),
                      ),
                    ),
                    Image.asset(
                      'assets/brand/shotti_mascot_auth_wink.png',
                      width: 108,
                      height: 108,
                      fit: BoxFit.contain,
                      cacheWidth: 380,
                      filterQuality: FilterQuality.high,
                    ),
                    const ShottiCodedSparkles(size: 196),
                  ],
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  isSignUp ? 'Start recreating' : 'Welcome back',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 27,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.8,
                    color: AppColors.obsidian,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isSignUp
                      ? 'Your saved inspiration and recreations, ready anywhere.'
                      : 'Your references are waiting for their next take.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 18),

                // Neutral cool-gray gliding Sign In / Sign Up switcher
                LiquidRubberSwitcher<_AuthStep>(
                  selectedValue: _step,
                  onChanged: (next) => _openStep(next),
                  items: const [
                    LiquidSegmentItem<_AuthStep>(
                      value: _AuthStep.signIn,
                      label: 'Log In',
                      semanticLabel: 'Log In mode',
                    ),
                    LiquidSegmentItem<_AuthStep>(
                      value: _AuthStep.signUp,
                      label: 'Sign Up',
                      semanticLabel: 'Sign Up mode',
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                AnimatedSize(
                  duration: AppMotion.resolveDuration(
                    context,
                    const Duration(milliseconds: 200),
                  ),
                  curve: AppMotion.easeOutExpo,
                  child: _errorMessage != null
                      ? Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF2F2),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0xFFFECACA),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.error_outline_rounded,
                                  color: Color(0xFFDC2626),
                                  size: 19,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    _errorMessage!,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFFB91C1C),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),

                // Clean pure white form surface with external field validation & strength meter
                Builder(
                  builder: (context) {
                    final String? nameError =
                        isSignUp && (_nameTouched || _hasSubmitted)
                        ? _validateName(_nameController.text)
                        : null;
                    final bool isNameValid =
                        isSignUp &&
                        _nameController.text.trim().isNotEmpty &&
                        _validateName(_nameController.text) == null;

                    final String? emailError = (_emailTouched || _hasSubmitted)
                        ? _validateEmail(_emailController.text)
                        : null;
                    final bool isEmailValid =
                        _emailController.text.trim().isNotEmpty &&
                        _validateEmail(_emailController.text) == null;

                    final String? passwordError =
                        (_passwordTouched || _hasSubmitted)
                        ? _validatePassword(
                            _passwordController.text,
                            isSignUp: isSignUp,
                          )
                        : null;
                    final bool showStrengthPanel =
                        isSignUp &&
                        (_passwordFocus.hasFocus ||
                            _passwordController.text.isNotEmpty ||
                            _hasSubmitted);

                    return Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x10171216),
                            blurRadius: 24,
                            offset: Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (isSignUp) ...[
                            _AuthInputField(
                              controller: _nameController,
                              focusNode: _nameFocus,
                              hintText: 'Your Name',
                              icon: Icons.person_outline_rounded,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.name],
                              errorText: nameError,
                              isValid: isNameValid,
                              onSubmitted: (_) => _emailFocus.requestFocus(),
                            ),
                            const SizedBox(height: 12),
                          ],
                          _AuthInputField(
                            controller: _emailController,
                            focusNode: _emailFocus,
                            hintText: 'Email Address',
                            icon: Icons.mail_outline_rounded,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.email],
                            errorText: emailError,
                            isValid: isEmailValid,
                            onSubmitted: (_) => _passwordFocus.requestFocus(),
                          ),
                          const SizedBox(height: 12),
                          _AuthInputField(
                            controller: _passwordController,
                            focusNode: _passwordFocus,
                            hintText: isSignUp ? 'Create Password' : 'Password',
                            icon: Icons.lock_outline_rounded,
                            obscureText: _obscurePassword,
                            textInputAction: TextInputAction.done,
                            autofillHints: isSignUp
                                ? const [AutofillHints.newPassword]
                                : const [AutofillHints.password],
                            errorText: passwordError,
                            onSubmitted: (_) => _submitEmailAuth(),
                            suffixIcon: IconButton(
                              tooltip: _obscurePassword
                                  ? 'Show password'
                                  : 'Hide password',
                              onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                size: 20,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          AnimatedSize(
                            duration: AppMotion.resolveDuration(
                              context,
                              const Duration(milliseconds: 220),
                            ),
                            curve: AppMotion.easeOutExpo,
                            alignment: Alignment.topCenter,
                            child: showStrengthPanel
                                ? Padding(
                                    padding: const EdgeInsets.only(top: 10),
                                    child: _PasswordStrengthPanel(
                                      strength: _PasswordStrength.evaluate(
                                        _passwordController.text,
                                      ),
                                    ),
                                  )
                                : const SizedBox.shrink(),
                          ),
                          const SizedBox(height: 18),
                          SpringPressable(
                            pressedScale: 0.97,
                            onTap: busy ? null : _submitEmailAuth,
                            child: Container(
                              height: 52,
                              decoration: BoxDecoration(
                                color: AppColors.obsidian,
                                borderRadius: BorderRadius.circular(999),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x22171216),
                                    blurRadius: 14,
                                    offset: Offset(0, 5),
                                  ),
                                ],
                              ),
                              alignment: Alignment.center,
                              child: _isLoading
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      isSignUp ? 'Create Account' : 'Log In',
                                      style: const TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: -0.2,
                                        color: Colors.white,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),

                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Divider(
                        color: AppColors.textPrimary.withValues(alpha: 0.10),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        'or',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Divider(
                        color: AppColors.textPrimary.withValues(alpha: 0.10),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _buildGoogleButton(),
                const SizedBox(height: 10),
                Center(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: busy ? null : _continueAsGuest,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: Text(
                        'Continue as Guest',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
                if (widget.showReplayOnboarding)
                  Center(
                    child: GestureDetector(
                      key: const Key('auth_replay_onboarding_button'),
                      behavior: HitTestBehavior.opaque,
                      onTap: busy ? null : _replayOnboarding,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.replay_rounded,
                              size: 16,
                              color: AppColors.textSecondary,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Replay guide',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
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
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Duration switchDuration = AppMotion.resolveDuration(
      context,
      const Duration(milliseconds: 260),
    );
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: _step != _AuthStep.welcome,
        child: StudioContentFrame(
          child: AnimatedSwitcher(
            duration: switchDuration,
            switchInCurve: AppMotion.easeOutExpo,
            switchOutCurve: Curves.easeInCubic,
            child: _step == _AuthStep.welcome
                ? _buildWelcomeStep(context)
                : _buildAuthFormStep(context),
          ),
        ),
      ),
    );
  }
}

class _AuthInputField extends StatelessWidget {
  const _AuthInputField({
    required this.controller,
    required this.focusNode,
    required this.hintText,
    required this.icon,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.suffixIcon,
    this.onSubmitted,
    this.errorText,
    this.isValid = false,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String hintText;
  final IconData icon;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final Widget? suffixIcon;
  final ValueChanged<String>? onSubmitted;
  final String? errorText;
  final bool isValid;

  @override
  Widget build(BuildContext context) {
    final bool hasError = errorText != null && errorText!.isNotEmpty;
    final bool isFocused = focusNode.hasFocus;

    final Color fillColor = hasError
        ? const Color(0xFFFEF2F2)
        : isFocused
        ? Colors.white
        : const Color(0xFFF5F5F8);
    final Color borderColor = hasError
        ? const Color(0xFFDC2626)
        : isFocused
        ? AppColors.obsidian
        : const Color(0xFFE6E6EC);
    final double borderWidth = hasError || isFocused ? 1.5 : 1.0;
    final Color iconColor = hasError
        ? const Color(0xFFDC2626)
        : isFocused
        ? AppColors.obsidian
        : AppColors.textSecondary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnimatedContainer(
          duration: AppMotion.resolveDuration(
            context,
            const Duration(milliseconds: 180),
          ),
          curve: AppMotion.easeOutExpo,
          height: 52,
          padding: const EdgeInsets.only(left: 14, right: 6),
          decoration: BoxDecoration(
            color: fillColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor, width: borderWidth),
            boxShadow: isFocused && !hasError
                ? const [
                    BoxShadow(
                      color: Color(0x14171216),
                      blurRadius: 12,
                      offset: Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: Row(
            children: [
              Icon(icon, size: 20, color: iconColor),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: controller,
                  focusNode: focusNode,
                  obscureText: obscureText,
                  keyboardType: keyboardType,
                  textInputAction: textInputAction,
                  autofillHints: autofillHints,
                  onSubmitted: onSubmitted,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: hintText,
                    hintStyle: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary.withValues(alpha: 0.70),
                    ),
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    isCollapsed: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              if (suffixIcon != null)
                suffixIcon!
              else if (isValid && !hasError)
                const Padding(
                  padding: EdgeInsets.only(right: 8),
                  child: Icon(
                    Icons.check_circle_rounded,
                    size: 18,
                    color: AppColors.success,
                  ),
                ),
            ],
          ),
        ),
        AnimatedSize(
          duration: AppMotion.resolveDuration(
            context,
            const Duration(milliseconds: 180),
          ),
          curve: AppMotion.easeOutExpo,
          alignment: Alignment.topLeft,
          child: hasError
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(4, 6, 4, 2),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 1),
                        child: Icon(
                          Icons.error_outline_rounded,
                          size: 14.5,
                          color: Color(0xFFDC2626),
                        ),
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          errorText!,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            height: 1.3,
                            color: Color(0xFFB91C1C),
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

class _PasswordStrength {
  const _PasswordStrength({
    required this.hasMinLength,
    required this.hasMixedCase,
    required this.hasNumber,
    required this.hasSpecial,
    required this.score,
  });

  final bool hasMinLength;
  final bool hasMixedCase;
  final bool hasNumber;
  final bool hasSpecial;
  final int score;

  factory _PasswordStrength.evaluate(String password) {
    final bool hasMinLength = password.length >= 8;
    final bool hasMixedCase =
        RegExp(r'[A-Z]').hasMatch(password) &&
        RegExp(r'[a-z]').hasMatch(password);
    final bool hasNumber = RegExp(r'[0-9]').hasMatch(password);
    final bool hasSpecial = RegExp(r'[^A-Za-z0-9]').hasMatch(password);

    final int metCount = [
      hasMinLength,
      hasMixedCase,
      hasNumber,
      hasSpecial,
    ].where((m) => m).length;

    final int score;
    if (password.isEmpty) {
      score = 0;
    } else if (!hasMinLength) {
      score = 1;
    } else {
      score = metCount.clamp(1, 4);
    }

    return _PasswordStrength(
      hasMinLength: hasMinLength,
      hasMixedCase: hasMixedCase,
      hasNumber: hasNumber,
      hasSpecial: hasSpecial,
      score: score,
    );
  }

  String get label => switch (score) {
    0 => 'Enter a password',
    1 => 'Weak',
    2 => 'Fair',
    3 => 'Good',
    _ => 'Strong',
  };

  Color get color => switch (score) {
    0 => const Color(0xFF9CA3AF),
    1 => const Color(0xFFDC2626),
    2 => const Color(0xFFD97706),
    3 => const Color(0xFF2563EB),
    _ => AppColors.success,
  };

  Color get badgeBg => switch (score) {
    0 => const Color(0xFFECECF2),
    1 => const Color(0xFFFEE2E2),
    2 => const Color(0xFFFEF3C7),
    3 => const Color(0xFFDBEAFE),
    _ => AppColors.successTint,
  };
}

class _PasswordStrengthPanel extends StatelessWidget {
  const _PasswordStrengthPanel({required this.strength});

  final _PasswordStrength strength;

  @override
  Widget build(BuildContext context) {
    final Duration animDuration = AppMotion.resolveDuration(
      context,
      const Duration(milliseconds: 220),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 2, 4, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Text(
                'Password strength',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                ),
              ),
              const Spacer(),
              AnimatedContainer(
                duration: animDuration,
                curve: AppMotion.easeOutExpo,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: strength.badgeBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  strength.label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: strength.score == 0
                        ? AppColors.textSecondary
                        : strength.color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (int i = 0; i < 4; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: AnimatedContainer(
                    duration: animDuration,
                    curve: AppMotion.easeOutExpo,
                    height: 5,
                    decoration: BoxDecoration(
                      color: i < strength.score
                          ? strength.color
                          : const Color(0xFFE5E5EC),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 5,
                child: _PasswordRuleItem(
                  label: '8+ characters',
                  met: strength.hasMinLength,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                flex: 6,
                child: _PasswordRuleItem(
                  label: 'Upper & lowercase',
                  met: strength.hasMixedCase,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 5,
                child: _PasswordRuleItem(
                  label: 'A number',
                  met: strength.hasNumber,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                flex: 6,
                child: _PasswordRuleItem(
                  label: 'Special symbol',
                  met: strength.hasSpecial,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PasswordRuleItem extends StatelessWidget {
  const _PasswordRuleItem({required this.label, required this.met});

  final String label;
  final bool met;

  @override
  Widget build(BuildContext context) {
    final Duration animDuration = AppMotion.resolveDuration(
      context,
      const Duration(milliseconds: 180),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: AnimatedContainer(
            duration: animDuration,
            curve: AppMotion.easeOutExpo,
            width: 14.5,
            height: 14.5,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: met ? AppColors.success : Colors.transparent,
              border: Border.all(
                color: met ? AppColors.success : const Color(0xFFC8C8D4),
                width: 1.4,
              ),
            ),
            alignment: Alignment.center,
            child: met
                ? const Icon(Icons.check_rounded, size: 10, color: Colors.white)
                : null,
          ),
        ),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            label,
            softWrap: true,
            style: TextStyle(
              fontSize: 11.5,
              height: 1.25,
              fontWeight: met ? FontWeight.w600 : FontWeight.w500,
              color: met ? AppColors.textPrimary : AppColors.textMuted,
            ),
          ),
        ),
      ],
    );
  }
}

/// Crisp vector Google `G` logo mark for Google Sign-In buttons.
class _GoogleGMark extends StatelessWidget {
  const _GoogleGMark({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _GoogleGMarkPainter()),
    );
  }
}

class _GoogleGMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double s = size.shortestSide;
    final Offset c = Offset(s / 2, s / 2);
    final double r = s * 0.41;
    final double stroke = s * 0.17;
    final Rect oval = Rect.fromCircle(center: c, radius: r);

    Paint arcPaint(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    // Red top-left arc
    canvas.drawArc(
      oval,
      -math.pi * 0.80,
      math.pi * 0.56,
      false,
      arcPaint(const Color(0xFFEA4335)),
    );
    // Yellow bottom-left arc
    canvas.drawArc(
      oval,
      math.pi * 0.68,
      math.pi * 0.52,
      false,
      arcPaint(const Color(0xFFFBBC05)),
    );
    // Green bottom-right arc
    canvas.drawArc(
      oval,
      math.pi * 0.16,
      math.pi * 0.54,
      false,
      arcPaint(const Color(0xFF34A853)),
    );
    // Blue right-side arc
    canvas.drawArc(
      oval,
      -math.pi * 0.06,
      math.pi * 0.25,
      false,
      arcPaint(const Color(0xFF4285F4)),
    );
    // Blue horizontal crossbar
    canvas.drawLine(
      Offset(c.dx, c.dy),
      Offset(c.dx + r + stroke * 0.46, c.dy),
      Paint()
        ..color = const Color(0xFF4285F4)
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.butt,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
