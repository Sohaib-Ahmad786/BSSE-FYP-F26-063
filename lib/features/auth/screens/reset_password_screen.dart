// lib/features/auth/screens/reset_password_screen.dart

import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../validators/auth_validators.dart';

/// Toddl-AR in-app password reset screen.
///
/// Accepts a Firebase password-reset `oobCode`, validates it with
/// [AuthService.verifyPasswordResetCode], and completes the reset with
/// [AuthService.confirmPasswordReset].
///
/// IMPORTANT: This screen only works when a valid `oobCode` is supplied by
/// a deep-link handler. Without one, Firebase's reset email opens the
/// hosted web page instead. See project notes.
class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({
    super.key,
    required this.oobCode,
    this.authService,
    this.onResetSuccess,
    this.onCancel,
  });

  /// The Firebase password-reset action code (`oobCode` query parameter).
  final String oobCode;

  /// Optional injection point for tests.
  final AuthService? authService;

  /// Called after Firebase confirms the password was changed.
  final VoidCallback? onResetSuccess;

  /// Called when the user cancels / the code is invalid.
  final VoidCallback? onCancel;

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  late final AuthService _auth;

  bool _verifying = true;
  bool _submitting = false;
  bool _passwordVisible = false;
  bool _confirmVisible = false;
  bool _codeValid = false;
  bool _done = false;
  String? _verifiedEmail;
  String? _error;

  @override
  void initState() {
    super.initState();
    _auth = widget.authService ?? AuthService();
    _verifyCode();
  }

  @override
  void dispose() {
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _verifyCode() async {
    setState(() {
      _verifying = true;
      _error = null;
    });
    try {
      final email = await _auth.verifyPasswordResetCode(widget.oobCode);
      if (!mounted) return;
      setState(() {
        _verifiedEmail = email;
        _codeValid = true;
      });
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _codeValid = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _codeValid = false;
        _error =
            'This reset link is invalid or has expired. Please request '
            'a new one.';
      });
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  Future<void> _submit() async {
    if (_submitting || !_codeValid) return;
    FocusScope.of(context).unfocus();
    setState(() => _error = null);

    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _submitting = true);
    try {
      await _auth.confirmPasswordReset(
        code: widget.oobCode,
        newPassword: _passwordCtrl.text, // never trimmed
      );
      if (!mounted) return;
      setState(() => _done = true);
      widget.onResetSuccess?.call();
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _error =
            'Could not reset your password. The link may have expired.',
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _cancel() {
    final external = widget.onCancel;
    if (external != null) {
      external();
      return;
    }
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _RpPalette.sky,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, color: _RpPalette.ink),
          onPressed: _cancel,
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: _buildContent(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_verifying) {
      return const Padding(
        padding: EdgeInsets.only(top: 80),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (!_codeValid) {
      return _InfoCard(
        icon: Icons.link_off_rounded,
        iconColor: const Color(0xFFB3261E),
        iconBackground: _RpPalette.coral.withValues(alpha: 0.2),
        title: 'Link unavailable',
        body:
            _error ??
            'This reset link is invalid or has expired. Please request a '
                'new password-reset email.',
        actionLabel: 'Back to Log in',
        onAction: _cancel,
      );
    }
    if (_done) {
      return _InfoCard(
        icon: Icons.check_circle_rounded,
        iconColor: const Color(0xFF2E8B5B),
        iconBackground: _RpPalette.mint.withValues(alpha: 0.35),
        title: 'Password updated',
        body:
            'Your password has been changed. You can now log in with your '
            'new password.',
        actionLabel: 'Back to Log in',
        onAction: _cancel,
      );
    }
    return _buildForm();
  }

  Widget _buildForm() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: _RpPalette.ink.withValues(alpha: 0.06),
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
            Text(
              'Choose a new password',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: _RpPalette.ink,
              ),
            ),
            if (_verifiedEmail != null) ...[
              const SizedBox(height: 6),
              Text(
                'for $_verifiedEmail',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: _RpPalette.inkSoft),
              ),
            ],
            const SizedBox(height: 20),
            _label('New Password', Icons.lock_rounded),
            const SizedBox(height: 6),
            TextFormField(
              controller: _passwordCtrl,
              obscureText: !_passwordVisible,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newPassword],
              enabled: !_submitting,
              validator: AuthValidators.password,
              style: const TextStyle(fontSize: 15, color: _RpPalette.ink),
              decoration: _fieldDecoration(
                hint: 'Create a strong password',
                icon: Icons.lock_rounded,
                suffix: IconButton(
                  tooltip: _passwordVisible ? 'Hide password' : 'Show password',
                  onPressed: () =>
                      setState(() => _passwordVisible = !_passwordVisible),
                  icon: Icon(
                    _passwordVisible
                        ? Icons.visibility_off_rounded
                        : Icons.visibility_rounded,
                    color: _RpPalette.inkSoft,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            _StrengthBar(password: _passwordCtrl.text),
            const SizedBox(height: 14),
            _label('Confirm New Password', Icons.lock_outline_rounded),
            const SizedBox(height: 6),
            TextFormField(
              controller: _confirmCtrl,
              obscureText: !_confirmVisible,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.newPassword],
              enabled: !_submitting,
              onFieldSubmitted: (_) => _submit(),
              validator: (v) =>
                  AuthValidators.confirmPassword(v, _passwordCtrl.text),
              style: const TextStyle(fontSize: 15, color: _RpPalette.ink),
              decoration: _fieldDecoration(
                hint: 'Re-enter your new password',
                icon: Icons.lock_outline_rounded,
                suffix: IconButton(
                  tooltip: _confirmVisible ? 'Hide password' : 'Show password',
                  onPressed: () =>
                      setState(() => _confirmVisible = !_confirmVisible),
                  icon: Icon(
                    _confirmVisible
                        ? Icons.visibility_off_rounded
                        : Icons.visibility_rounded,
                    color: _RpPalette.inkSoft,
                  ),
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              _RpBanner.error(_error!),
            ],
            const SizedBox(height: 18),
            SizedBox(
              height: 54,
              child: ElevatedButton(
                onPressed: _submitting ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _RpPalette.primary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: _RpPalette.primary.withValues(
                    alpha: 0.55,
                  ),
                  disabledForegroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: _submitting
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          valueColor: AlwaysStoppedAnimation(Colors.white),
                        ),
                      )
                    : const Text(
                        'Reset Password',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String text, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 16, color: _RpPalette.primary),
        const SizedBox(width: 6),
        Text(
          text,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: _RpPalette.ink,
          ),
        ),
      ],
    );
  }

  InputDecoration _fieldDecoration({
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: _RpPalette.inkSoft.withValues(alpha: 0.7)),
      prefixIcon: Icon(icon, color: _RpPalette.primary),
      suffixIcon: suffix,
      filled: true,
      fillColor: const Color(0xFFF5F9FF),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: _RpPalette.skyDeep),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: _RpPalette.primary, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: _RpPalette.coral, width: 1.4),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: _RpPalette.coral, width: 1.6),
      ),
      errorStyle: const TextStyle(fontSize: 12.5, color: Color(0xFFB3261E)),
    );
  }
}

// =====================================================================
// Palette + private widgets
// =====================================================================

class _RpPalette {
  static const sky = Color(0xFFEAF6FF);
  static const skyDeep = Color(0xFFCDE8FF);
  static const ink = Color(0xFF1F2A44);
  static const inkSoft = Color(0xFF64708A);
  static const primary = Color(0xFF3A7BD5);
  static const mint = Color(0xFFA8E6CF);
  static const coral = Color(0xFFFFA69E);
}

class _StrengthBar extends StatelessWidget {
  const _StrengthBar({required this.password});

  final String password;

  @override
  Widget build(BuildContext context) {
    final score = AuthValidators.passwordStrength(password);
    final colors = [
      _RpPalette.inkSoft.withValues(alpha: 0.3),
      _RpPalette.coral,
      const Color(0xFFFFE29A),
      _RpPalette.mint,
      const Color(0xFF3FB37F),
    ];
    final labels = ['Too short', 'Weak', 'Fair', 'Good', 'Strong'];
    return Row(
      children: [
        for (var i = 0; i < 4; i++) ...[
          Expanded(
            child: Container(
              height: 6,
              margin: EdgeInsets.only(right: i == 3 ? 0 : 6),
              decoration: BoxDecoration(
                color: i < score ? colors[score] : colors[0],
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        ],
        const SizedBox(width: 10),
        SizedBox(
          width: 64,
          child: Text(
            password.isEmpty ? '' : labels[score],
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: colors[score],
            ),
          ),
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.title,
    required this.body,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final String title;
  final String body;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 40),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: _RpPalette.ink.withValues(alpha: 0.06),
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
                  color: iconBackground,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 38, color: iconColor),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: _RpPalette.ink,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              body,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                height: 1.45,
                color: _RpPalette.inkSoft,
              ),
            ),
            const SizedBox(height: 18),
            OutlinedButton(
              onPressed: onAction,
              style: OutlinedButton.styleFrom(
                foregroundColor: _RpPalette.primary,
                side: const BorderSide(color: _RpPalette.primary),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: Text(actionLabel),
            ),
          ],
        ),
      ),
    );
  }
}

class _RpBanner extends StatelessWidget {
  const _RpBanner.error(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: _RpPalette.coral.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _RpPalette.coral),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 18,
            color: Color(0xFFB3261E),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 13,
                height: 1.35,
                color: Color(0xFF7A1D18),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
