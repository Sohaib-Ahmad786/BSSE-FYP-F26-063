// lib/features/auth/screens/forgot_password_screen.dart

import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../validators/auth_validators.dart';

/// Toddl-AR forgot-password screen.
///
/// Sends a Firebase password-reset email. Deliberately does NOT reveal
/// whether an email is registered — the confirmation is identical for
/// existing and non-existing accounts (Firebase enumeration protection).
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({
    super.key,
    this.authService,
    this.onBackToLogin,
  });

  /// Optional injection point for tests. Defaults to a real [AuthService].
  final AuthService? authService;

  /// Invoked when the user taps "Back to Log in". If null, a `pop` is
  /// attempted (safe if the screen was pushed).
  final VoidCallback? onBackToLogin;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();

  late final AuthService _auth;

  bool _sending = false;
  bool _sent = false; // success state → shows resend button
  String? _error;

  @override
  void initState() {
    super.initState();
    _auth = widget.authService ?? AuthService();
    _emailCtrl.addListener(_clearError);
  }

  @override
  void dispose() {
    _emailCtrl.removeListener(_clearError);
    _emailCtrl.dispose();
    super.dispose();
  }

  void _clearError() {
    if (_error == null || !mounted) return;
    setState(() => _error = null);
  }

  void _goBack() {
    final external = widget.onBackToLogin;
    if (external != null) {
      external();
      return;
    }
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _send() async {
    if (_sending) return;
    FocusScope.of(context).unfocus();
    setState(() => _error = null);

    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _sending = true);
    try {
      await _auth.sendPasswordResetEmail(_emailCtrl.text.trim());
      if (!mounted) return;
      setState(() => _sent = true);
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() =>
      _error = 'Could not send the email. Please try again shortly.');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _FpPalette.sky,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          tooltip: 'Back to log in',
          icon: const Icon(Icons.arrow_back_rounded,
              color: _FpPalette.ink),
          onPressed: _goBack,
        ),
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              keyboardDismissBehavior:
              ScrollViewKeyboardDismissBehavior.onDrag,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _LockIllustration(),
                      const SizedBox(height: 18),
                      Text(
                        'Forgot Password?',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: _FpPalette.ink,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'No worries — enter the email you used for Toddl-AR '
                            'and we\'ll send you a link to reset your password.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.45,
                          color: _FpPalette.inkSoft,
                        ),
                      ),
                      const SizedBox(height: 22),
                      if (_sent) _buildSentCard() else _buildFormCard(),
                      const SizedBox(height: 18),
                      TextButton.icon(
                        onPressed: _goBack,
                        icon: const Icon(Icons.login_rounded, size: 18),
                        label: const Text('Back to Log in'),
                        style: TextButton.styleFrom(
                          foregroundColor: _FpPalette.primary,
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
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
            color: _FpPalette.ink.withValues(alpha: 0.06),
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
            Row(
              children: [
                Icon(Icons.alternate_email_rounded,
                    size: 16, color: _FpPalette.primary),
                const SizedBox(width: 6),
                Text(
                  'Email Address',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _FpPalette.ink,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.email],
              enabled: !_sending,
              validator: AuthValidators.email,
              onFieldSubmitted: (_) => _send(),
              style: const TextStyle(fontSize: 15, color: _FpPalette.ink),
              decoration: _fieldDecoration(
                hint: 'Enter your email address',
                icon: Icons.email_rounded,
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              _FpBanner.error(_error!),
            ],
            const SizedBox(height: 18),
            SizedBox(
              height: 54,
              child: ElevatedButton(
                onPressed: _sending ? null : _send,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _FpPalette.primary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor:
                  _FpPalette.primary.withValues(alpha: 0.55),
                  disabledForegroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: _sending
                    ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    valueColor: AlwaysStoppedAnimation(Colors.white),
                  ),
                )
                    : const Text(
                  'Send Reset Link',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'For your security, we won\'t confirm whether an account '
                  'exists for this email.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.5,
                height: 1.4,
                color: _FpPalette.inkSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSentCard() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: _FpPalette.ink.withValues(alpha: 0.06),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: _FpPalette.mint.withValues(alpha: 0.45),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.mark_email_read_rounded,
                  size: 38, color: Color(0xFF2E8B5B)),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Check your inbox',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: _FpPalette.ink,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'If an account exists for this email, password-reset '
                'instructions will be sent. Please check your inbox and spam '
                'folder.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              height: 1.45,
              color: _FpPalette.inkSoft,
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            _FpBanner.error(_error!),
          ],
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: _sending ? null : _send,
            icon: _sending
                ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
                : const Icon(Icons.refresh_rounded, size: 18),
            label: Text(_sending ? 'Sending…' : 'Resend reset link'),
            style: OutlinedButton.styleFrom(
              foregroundColor: _FpPalette.primary,
              side: const BorderSide(color: _FpPalette.primary),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _fieldDecoration({
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle:
      TextStyle(color: _FpPalette.inkSoft.withValues(alpha: 0.7)),
      prefixIcon: Icon(icon, color: _FpPalette.primary),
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
        borderSide: BorderSide(color: _FpPalette.skyDeep),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: _FpPalette.primary, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: _FpPalette.coral, width: 1.4),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: _FpPalette.coral, width: 1.6),
      ),
      errorStyle:
      const TextStyle(fontSize: 12.5, color: Color(0xFFB3261E)),
    );
  }
}

// =====================================================================
// Palette + private widgets
// =====================================================================

class _FpPalette {
  static const sky = Color(0xFFEAF6FF);
  static const skyDeep = Color(0xFFCDE8FF);
  static const ink = Color(0xFF1F2A44);
  static const inkSoft = Color(0xFF64708A);
  static const primary = Color(0xFF3A7BD5);
  static const mint = Color(0xFFA8E6CF);
  static const coral = Color(0xFFFFA69E);
  static const lavender = Color(0xFFCDB4F6);
  static const pastelYellow = Color(0xFFFFE29A);
}

class _LockIllustration extends StatelessWidget {
  const _LockIllustration();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 110,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 86,
            height: 86,
            decoration: BoxDecoration(
              color: _FpPalette.lavender.withValues(alpha: 0.35),
              shape: BoxShape.circle,
            ),
          ),
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: _FpPalette.ink.withValues(alpha: 0.08),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: const Icon(
              Icons.lock_reset_rounded,
              size: 36,
              color: _FpPalette.primary,
            ),
          ),
          Positioned(
            top: 6,
            right: 30,
            child: Icon(Icons.star_rounded,
                size: 20, color: _FpPalette.pastelYellow),
          ),
          Positioned(
            bottom: 10,
            left: 28,
            child: Icon(Icons.auto_awesome_rounded,
                size: 18, color: _FpPalette.coral),
          ),
        ],
      ),
    );
  }
}

class _FpBanner extends StatelessWidget {
  const _FpBanner._({
    required this.message,
    required this.background,
    required this.border,
    required this.iconColor,
    required this.textColor,
    required this.icon,
  });

  factory _FpBanner.error(String message) => _FpBanner._(
    message: message,
    background: _FpPalette.coral.withValues(alpha: 0.15),
    border: _FpPalette.coral,
    iconColor: const Color(0xFFB3261E),
    textColor: const Color(0xFF7A1D18),
    icon: Icons.error_outline_rounded,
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
                  fontSize: 13, height: 1.35, color: textColor),
            ),
          ),
        ],
      ),
    );
  }
}