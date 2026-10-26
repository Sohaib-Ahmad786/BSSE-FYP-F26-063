// lib/features/auth/screens/login_screen.dart

import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../validators/auth_validators.dart';
import 'signup_screen.dart';
import 'forgot_password_screen.dart';

/// Toddl-AR login screen.
///
/// Parent-facing. On success it only invokes [onLoginSuccess] if the
/// account's email is verified. Unverified users are signed out and offered
/// a resend action, so the screen is safe to use even before any Home route
/// exists.
class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    this.authService,
    this.onLoginSuccess,
    this.onGoToSignup,
  });

  /// Optional injection point for tests. Defaults to a real [AuthService].
  final AuthService? authService;

  /// Invoked only after Firebase sign-in AND a verified email.
  final VoidCallback? onLoginSuccess;

  /// Invoked when the user taps "Sign Up".
  ///
  /// If null, [LoginScreen] opens the existing [SignupScreen] directly so
  /// the "Sign Up" link never disappears.
  final VoidCallback? onGoToSignup;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  late final AuthService _auth;

  bool _passwordVisible = false;
  bool _signingIn = false;
  final bool _resetting = false;
  bool _resending = false;

  String? _formError; // shown in the red banner
  String? _infoMessage; // shown in the green banner (reset / resend)
  bool _showUnverifiedPanel = false;

  @override
  void initState() {
    super.initState();
    _auth = widget.authService ?? AuthService();
    _emailCtrl.addListener(_clearErrorsOnEdit);
    _passwordCtrl.addListener(_clearErrorsOnEdit);
  }

  @override
  void dispose() {
    _emailCtrl.removeListener(_clearErrorsOnEdit);
    _passwordCtrl.removeListener(_clearErrorsOnEdit);
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  void _clearErrorsOnEdit() {
    if (_formError == null && _infoMessage == null) return;
    if (!mounted) return;
    setState(() {
      _formError = null;
      _infoMessage = null;
    });
  }

  // ------------------------------------------------------------------
  // Sign Up navigation
  // ------------------------------------------------------------------

  /// Opens Signup. Uses [LoginScreen.onGoToSignup] if the caller supplied
  /// one; otherwise opens the existing [SignupScreen] with a `pop`-based
  /// "Log in" callback that safely returns here — no named routes, no
  /// duplicated Signup screens, no infinite loops.
  void _handleGoToSignup() {
    final external = widget.onGoToSignup;
    if (external != null) {
      external();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SignupScreen(
          onGoToLogin: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            }
          },
        ),
      ),
    );
  }

  // ------------------------------------------------------------------
  // Log in
  // ------------------------------------------------------------------

  Future<void> _signIn() async {
    FocusScope.of(context).unfocus();
    if (_signingIn) return;
    setState(() {
      _formError = null;
      _infoMessage = null;
      _showUnverifiedPanel = false;
    });

    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _signingIn = true);
    try {
      final user = await _auth.signInWithEmail(
        email: _emailCtrl.text.trim(),
        password: _passwordCtrl.text, // untrimmed
      );

      // Reload to fetch the freshest emailVerified flag from the server.
      try {
        await user.reload();
      } catch (_) {
        if (!mounted) return;

        setState(() {
          _formError =
          'Could not verify your account status. '
              'Please check your internet connection and try again.';
        });

        return;
      }
      final refreshed = _auth.currentUser;

      if (refreshed == null) {
        throw const AuthFailure(
          code: 'unknown',
          message: 'Sign-in failed. Please try again.',
        );
      }

      if (refreshed.emailVerified) {
        if (!mounted) return;
        widget.onLoginSuccess?.call();
        // No navigation here — the caller decides where to go. If no
        // callback was supplied, we still show a friendly confirmation so
        // the screen is usable standalone.
        if (widget.onLoginSuccess == null && mounted) {
          setState(() => _infoMessage =
          'Signed in successfully. You can close this screen.');
        }
      } else {
        // Unverified: keep the session so "Resend" can work, but show the
        // gated panel and do NOT call onLoginSuccess.
        if (!mounted) return;
        setState(() => _showUnverifiedPanel = true);
      }
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() => _formError = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() =>
      _formError = 'Something went wrong. Please try again in a moment.');
    } finally {
      if (mounted) setState(() => _signingIn = false);
    }
  }

  // ------------------------------------------------------------------
  // Forgot password
  // ------------------------------------------------------------------

  Future<void> _forgotPassword() async {
    FocusScope.of(context).unfocus();
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ForgotPasswordScreen(
          onBackToLogin: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            }
          },
        ),
      ),
    );
  }
  // ------------------------------------------------------------------
  // Resend verification
  // ------------------------------------------------------------------

  Future<void> _resendVerification() async {
    if (_resending) return;
    setState(() {
      _formError = null;
      _infoMessage = null;
    });
    setState(() => _resending = true);
    try {
      await _auth.resendVerificationEmail();
      if (!mounted) return;
      setState(() => _infoMessage = 'Verification email sent. Check your inbox.');
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() => _formError = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() =>
      _formError = 'Could not resend the email. Please try again shortly.');
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  // ------------------------------------------------------------------
  // Build
  // ------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _Palette.sky,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 600;
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              keyboardDismissBehavior:
              ScrollViewKeyboardDismissBehavior.onDrag,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _BrandHeader(isWide: isWide),
                      const SizedBox(height: 20),
                      _buildFormCard(),
                      const SizedBox(height: 20),
                      // Always rendered — no null-guard hiding the row.
                      _BottomNavPrompt(onGoToSignup: _handleGoToSignup),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildFormCard() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: _Palette.ink.withValues(alpha: 0.06),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _FieldLabel('Email Address', icon: Icons.alternate_email_rounded),
            const SizedBox(height: 6),
            _AuthTextField(
              controller: _emailCtrl,
              hint: 'Enter your email address',
              icon: Icons.email_rounded,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              enabled: !_signingIn,
              validator: AuthValidators.email,
            ),
            const SizedBox(height: 14),

            _FieldLabel('Password', icon: Icons.lock_rounded),
            const SizedBox(height: 6),
            _AuthTextField(
              controller: _passwordCtrl,
              hint: 'Enter your password',
              icon: Icons.lock_rounded,
              obscureText: !_passwordVisible,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              enabled: !_signingIn,
              onFieldSubmitted: (_) => _signIn(),
              validator: (v) {
                final pw = v ?? '';
                if (pw.isEmpty) return 'Password is required.';
                return null; // full strength policy is enforced at signup
              },
              suffix: IconButton(
                tooltip: _passwordVisible ? 'Hide password' : 'Show password',
                onPressed: () =>
                    setState(() => _passwordVisible = !_passwordVisible),
                icon: Icon(
                  _passwordVisible
                      ? Icons.visibility_off_rounded
                      : Icons.visibility_rounded,
                  color: _Palette.inkSoft,
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _resetting ? null : _forgotPassword,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  minimumSize: const Size(0, 40),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  foregroundColor: _Palette.primary,
                ),
                child: _resetting
                    ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
                    : const Text(
                  'Forgot Password?',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),

            if (_formError != null) ...[
              const SizedBox(height: 4),
              _Banner.error(_formError!),
            ],
            if (_infoMessage != null) ...[
              const SizedBox(height: 4),
              _Banner.info(_infoMessage!),
            ],
            if (_showUnverifiedPanel) ...[
              const SizedBox(height: 8),
              _UnverifiedPanel(
                resending: _resending,
                onResend: _resendVerification,
              ),
            ],
            const SizedBox(height: 18),

            _PrimaryButton(
              label: 'Log In',
              icon: Icons.login_rounded,
              loading: _signingIn,
              onPressed: _signIn,
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================================================
// Palette (mirrors the Signup screen exactly)
// =====================================================================

class _Palette {
  static const sky = Color(0xFFEAF6FF);
  static const skyDeep = Color(0xFFCDE8FF);
  static const ink = Color(0xFF1F2A44);
  static const inkSoft = Color(0xFF64708A);
  static const primary = Color(0xFF3A7BD5);
  static const mint = Color(0xFFA8E6CF);
  static const lavender = Color(0xFFCDB4F6);
  static const coral = Color(0xFFFFA69E);
  static const pastelYellow = Color(0xFFFFE29A);
}

// =====================================================================
// Private widgets
// =====================================================================

class _BrandHeader extends StatelessWidget {
  const _BrandHeader({required this.isWide});

  final bool isWide;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 96,
          child: Stack(
            alignment: Alignment.center,
            children: [
              _Block(
                color: _Palette.mint,
                label: 'B',
                angle: -0.13,
                offset: const Offset(-58, 6),
              ),
              _Block(
                color: _Palette.pastelYellow,
                label: '2',
                angle: 0.11,
                offset: const Offset(58, 6),
              ),
              _Block(
                color: _Palette.lavender,
                label: '★',
                angle: -0.03,
                offset: Offset.zero,
              ),
              Positioned(
                top: 0,
                right: 28,
                child: Icon(
                  Icons.auto_awesome_rounded,
                  size: 18,
                  color: _Palette.coral,
                ),
              ),
              Positioned(
                bottom: 8,
                left: 24,
                child: Icon(
                  Icons.star_rounded,
                  size: 20,
                  color: _Palette.pastelYellow,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Toddl-AR',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: isWide ? 34 : 30,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.4,
            color: _Palette.ink,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Welcome Back!',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: _Palette.ink,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'Your child\'s learning adventure awaits.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: _Palette.inkSoft),
        ),
      ],
    );
  }
}

class _Block extends StatelessWidget {
  const _Block({
    required this.color,
    required this.label,
    required this.angle,
    required this.offset,
  });

  final Color color;
  final String label;
  final double angle;
  final Offset offset;

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: offset,
      child: Transform.rotate(
        angle: angle,
        child: Container(
          width: 64,
          height: 64,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: _Palette.ink.withValues(alpha: 0.08),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              color: _Palette.ink,
            ),
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text, {required this.icon});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: _Palette.primary),
        const SizedBox(width: 6),
        Text(
          text,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: _Palette.ink,
          ),
        ),
      ],
    );
  }
}

class _AuthTextField extends StatelessWidget {
  const _AuthTextField({
    required this.controller,
    required this.hint,
    required this.icon,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.obscureText = false,
    this.enabled = true,
    this.suffix,
    this.validator,
    this.onFieldSubmitted,
  });

  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final bool obscureText;
  final bool enabled;
  final Widget? suffix;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onFieldSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      autofillHints: autofillHints,
      obscureText: obscureText,
      enabled: enabled,
      validator: validator,
      onFieldSubmitted: onFieldSubmitted,
      style: const TextStyle(fontSize: 15, color: _Palette.ink),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: _Palette.inkSoft.withValues(alpha: 0.7)),
        prefixIcon: Icon(icon, color: _Palette.primary),
        suffixIcon: suffix,
        filled: true,
        fillColor: const Color(0xFFF5F9FF),
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: _Palette.skyDeep),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: _Palette.primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: _Palette.coral, width: 1.4),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: _Palette.coral, width: 1.6),
        ),
        errorStyle: const TextStyle(fontSize: 12.5, color: Color(0xFFB3261E)),
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({
    required this.label,
    required this.icon,
    required this.loading,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final bool loading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      child: ElevatedButton(
        onPressed: loading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: _Palette.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: _Palette.primary.withValues(alpha: 0.55),
          disabledForegroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: loading
            ? const SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2.4,
            valueColor: AlwaysStoppedAnimation(Colors.white),
          ),
        )
            : Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: Colors.white),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner._({
    required this.message,
    required this.background,
    required this.border,
    required this.iconColor,
    required this.textColor,
    required this.icon,
  });

  factory _Banner.error(String message) => _Banner._(
    message: message,
    background: _Palette.coral.withValues(alpha: 0.15),
    border: _Palette.coral,
    iconColor: const Color(0xFFB3261E),
    textColor: const Color(0xFF7A1D18),
    icon: Icons.error_outline_rounded,
  );

  factory _Banner.info(String message) => _Banner._(
    message: message,
    background: _Palette.mint.withValues(alpha: 0.25),
    border: _Palette.mint,
    iconColor: const Color(0xFF2E8B5B),
    textColor: const Color(0xFF1F5C3D),
    icon: Icons.check_circle_outline_rounded,
  );

  final String message;
  final Color background;
  final Color border;
  final Color iconColor;
  final Color textColor;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: iconColor),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 13,
                height: 1.35,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _UnverifiedPanel extends StatelessWidget {
  const _UnverifiedPanel({
    required this.resending,
    required this.onResend,
  });

  final bool resending;
  final VoidCallback onResend;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      decoration: BoxDecoration(
        color: _Palette.pastelYellow.withValues(alpha: 0.28),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _Palette.pastelYellow),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.mark_email_unread_rounded,
                  size: 18, color: Color(0xFF8A6300)),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Please verify your email before logging in. Check your '
                      'inbox for the verification link.',
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.35,
                    color: Color(0xFF6B4E00),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: resending ? null : onResend,
              icon: resending
                  ? const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
                  : const Icon(Icons.refresh_rounded, size: 16),
              label: Text(resending ? 'Sending…' : 'Resend verification email'),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF8A6300),
                padding: const EdgeInsets.symmetric(horizontal: 6),
                minimumSize: const Size(0, 36),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                textStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomNavPrompt extends StatelessWidget {
  const _BottomNavPrompt({required this.onGoToSignup});

  final VoidCallback onGoToSignup; // no longer nullable

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Don\'t have an account? ',
          style: TextStyle(fontSize: 14, color: _Palette.inkSoft),
        ),
        TextButton(
          onPressed: onGoToSignup,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            minimumSize: const Size(48, 44),
            tapTargetSize: MaterialTapTargetSize.padded,
            foregroundColor: _Palette.primary,
          ),
          child: const Text(
            'Sign Up',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          ),
        ),
      ],
    );
  }
}