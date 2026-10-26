// lib/features/auth/screens/signup_screen.dart

import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';

import '../services/auth_service.dart';
import '../validators/auth_validators.dart';

/// Toddl-AR signup screen.
///
/// Parent-facing: playful, trustworthy, and functional. On success it
/// shows an in-screen "Check your email" confirmation — no navigation to
/// a route that may not exist.
class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key, this.authService, this.onGoToLogin});

  /// Optional injection point for tests. Defaults to a real [AuthService].
  final AuthService? authService;

  /// Called when the user taps "Log in". If null, the link is hidden.
  final VoidCallback? onGoToLogin;

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameCtrl = TextEditingController();
  final _lastNameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  late final AuthService _auth;

  bool _passwordVisible = false;
  bool _confirmVisible = false;
  bool _submitting = false;
  String? _formError;
  SignupResult? _result; // non-null => show the "check your email" state
  bool _resending = false;

  @override
  void initState() {
    super.initState();
    _auth = widget.authService ?? AuthService();
    _passwordCtrl.addListener(_refreshStrength);
  }

  @override
  void dispose() {
    _passwordCtrl.removeListener(_refreshStrength);
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  void _refreshStrength() {
    // Cheap repaint for the strength bar; avoids rebuilding the whole form
    // on every keystroke by delegating to a small ValueListenable is
    // overkill here — a plain setState on the strength widget alone would
    // be more surgical, but the field count is small enough that this is
    // fine and keeps the code simpler.
    if (mounted) setState(() {});
  }

  // ------------------------------------------------------------------
  // Submit
  // ------------------------------------------------------------------

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _formError = null);

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    if (_submitting) return;

    setState(() => _submitting = true);
    try {
      final result = await _auth.createAccount(
        firstName: _firstNameCtrl.text.trim(),
        lastName: _lastNameCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
        password: _passwordCtrl.text, // untrimmed, exactly as typed
      );
      if (!mounted) return;
      setState(() => _result = result);
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() => _formError = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(
        () =>
            _formError = 'Something went wrong. Please try again in a moment.',
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _resend() async {
    if (_resending) return;
    setState(() {
      _resending = true;
      _formError = null;
    });
    try {
      await _auth.resendVerificationEmail();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Verification email sent.')));
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() => _formError = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _formError =
            'Could not resend the email. Please try again shortly.',
      );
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
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _BrandHeader(isWide: isWide),
                      const SizedBox(height: 20),
                      if (_result != null)
                        _SuccessCard(
                          result: _result!,
                          formError: _formError,
                          resending: _resending,
                          onResend: _resend,
                          onGoToLogin: widget.onGoToLogin,
                        )
                      else
                        _buildFormCard(context),
                      const SizedBox(height: 20),
                      if (_result == null)
                        _BottomNavPrompt(onGoToLogin: widget.onGoToLogin),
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

  Widget _buildFormCard(BuildContext context) {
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
            _FieldLabel('First Name', icon: Icons.face_rounded),
            const SizedBox(height: 6),
            _AuthTextField(
              controller: _firstNameCtrl,
              hint: 'Enter your first name',
              icon: Icons.person_rounded,
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.words,
              autofillHints: const [AutofillHints.givenName],
              enabled: !_submitting,
              validator: (v) => AuthValidators.name(v, label: 'First name'),
            ),
            const SizedBox(height: 14),

            _FieldLabel('Last Name', icon: Icons.badge_rounded),
            const SizedBox(height: 6),
            _AuthTextField(
              controller: _lastNameCtrl,
              hint: 'Enter your last name',
              icon: Icons.person_outline_rounded,
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.words,
              autofillHints: const [AutofillHints.familyName],
              enabled: !_submitting,
              validator: (v) => AuthValidators.name(v, label: 'Last name'),
            ),
            const SizedBox(height: 14),

            _FieldLabel('Email Address', icon: Icons.alternate_email_rounded),
            const SizedBox(height: 6),
            _AuthTextField(
              controller: _emailCtrl,
              hint: 'Enter your email address',
              icon: Icons.email_rounded,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              enabled: !_submitting,
              validator: AuthValidators.email,
            ),
            const SizedBox(height: 14),

            _FieldLabel('Password', icon: Icons.lock_rounded),
            const SizedBox(height: 6),
            _AuthTextField(
              controller: _passwordCtrl,
              hint: 'Create a strong password',
              icon: Icons.lock_rounded,
              obscureText: !_passwordVisible,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newPassword],
              enabled: !_submitting,
              validator: AuthValidators.password,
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
            const SizedBox(height: 8),
            _PasswordStrengthBar(password: _passwordCtrl.text),
            const SizedBox(height: 14),

            _FieldLabel('Confirm Password', icon: Icons.lock_outline_rounded),
            const SizedBox(height: 6),
            _AuthTextField(
              controller: _confirmCtrl,
              hint: 'Re-enter your password',
              icon: Icons.lock_outline_rounded,
              obscureText: !_confirmVisible,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.newPassword],
              enabled: !_submitting,
              onFieldSubmitted: (_) => _submit(),
              validator: (v) =>
                  AuthValidators.confirmPassword(v, _passwordCtrl.text),
              suffix: IconButton(
                tooltip: _confirmVisible ? 'Hide password' : 'Show password',
                onPressed: () =>
                    setState(() => _confirmVisible = !_confirmVisible),
                icon: Icon(
                  _confirmVisible
                      ? Icons.visibility_off_rounded
                      : Icons.visibility_rounded,
                  color: _Palette.inkSoft,
                ),
              ),
            ),
            const SizedBox(height: 8),

            if (_formError != null) ...[
              const SizedBox(height: 4),
              _ErrorBanner(message: _formError!),
            ],
            const SizedBox(height: 18),

            _PrimaryButton(
              label: 'Create Account',
              loading: _submitting,
              onPressed: _submit,
            ),
            const SizedBox(height: 14),
            Text(
              'By creating an account, you confirm that you are the '
              'parent or legal guardian of the child using Toddl-AR.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                height: 1.4,
                color: _Palette.inkSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================================================
// Private widgets
// =====================================================================

class _Palette {
  static const sky = Color(0xFFEAF6FF);
  static const skyDeep = Color(0xFFCDE8FF);
  static const ink = Color(0xFF1F2A44);
  static const inkSoft = Color(0xFF64708A);
  static const primary = Color(0xFF3A7BD5);
  // static const primaryDark = Color(0xFF2A5FA8);
  static const mint = Color(0xFFA8E6CF);
  static const lavender = Color(0xFFCDB4F6);
  static const coral = Color(0xFFFFA69E);
  static const pastelYellow = Color(0xFFFFE29A);
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader({required this.isWide});

  final bool isWide;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Illustration: overlapping rounded alphabet / number blocks.
        SizedBox(
          height: 96,
          child: Stack(
            alignment: Alignment.center,
            children: [
              _Block(
                color: _Palette.pastelYellow,
                label: 'A',
                angle: -0.14,
                offset: const Offset(-56, 6),
              ),
              _Block(
                color: _Palette.mint,
                label: '1',
                angle: 0.12,
                offset: const Offset(56, 6),
              ),
              _Block(
                color: _Palette.lavender,
                label: '★',
                angle: -0.04,
                offset: Offset.zero,
              ),
              Positioned(
                top: 0,
                right: 26,
                child: Icon(
                  Icons.star_rounded,
                  size: 20,
                  color: _Palette.pastelYellow,
                ),
              ),
              Positioned(
                bottom: 6,
                left: 22,
                child: Icon(
                  Icons.auto_awesome_rounded,
                  size: 18,
                  color: _Palette.coral,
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
          'Start your child\'s learning adventure',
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
    this.textCapitalization = TextCapitalization.none,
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
  final TextCapitalization textCapitalization;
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
      textCapitalization: textCapitalization,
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
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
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

class _PasswordStrengthBar extends StatelessWidget {
  const _PasswordStrengthBar({required this.password});

  final String password;

  @override
  Widget build(BuildContext context) {
    final score = AuthValidators.passwordStrength(password);
    final labels = ['Too short', 'Weak', 'Fair', 'Good', 'Strong'];
    final colors = [
      _Palette.inkSoft.withValues(alpha: 0.3),
      _Palette.coral,
      _Palette.pastelYellow,
      _Palette.mint,
      const Color(0xFF3FB37F),
    ];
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

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({
    required this.label,
    required this.loading,
    required this.onPressed,
  });

  final String label;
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
            : Text(
                label,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                ),
              ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: _Palette.coral.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _Palette.coral),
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

class _SuccessCard extends StatelessWidget {
  const _SuccessCard({
    required this.result,
    required this.formError,
    required this.resending,
    required this.onResend,
    required this.onGoToLogin,
  });

  final SignupResult result;
  final String? formError;
  final bool resending;
  final VoidCallback onResend;
  final VoidCallback? onGoToLogin;

  @override
  Widget build(BuildContext context) {
    final email = result.user.email ?? 'your email';
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: _Palette.mint.withValues(alpha: 0.45),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.mark_email_read_rounded,
                size: 44,
                color: Color(0xFF2E8B5B),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Check your email',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: _Palette.ink,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            result.emailVerificationSent
                ? 'We sent a verification link to $email. Tap it to finish '
                      'setting up your Toddl-AR account.'
                : 'Your account was created, but we couldn\'t send the '
                      'verification email just now. Tap "Resend" to try again.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              height: 1.45,
              color: _Palette.inkSoft,
            ),
          ),
          const SizedBox(height: 20),
          if (formError != null) ...[
            _ErrorBanner(message: formError!),
            const SizedBox(height: 14),
          ],
          OutlinedButton.icon(
            onPressed: resending ? null : onResend,
            icon: resending
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded, size: 18),
            label: Text(resending ? 'Sending…' : 'Resend email'),
            style: OutlinedButton.styleFrom(
              foregroundColor: _Palette.primary,
              side: const BorderSide(color: _Palette.primary),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
          if (onGoToLogin != null) ...[
            const SizedBox(height: 10),
            TextButton(
              onPressed: onGoToLogin,
              child: const Text('Back to log in'),
            ),
          ],
        ],
      ),
    );
  }
}

class _BottomNavPrompt extends StatelessWidget {
  const _BottomNavPrompt({required this.onGoToLogin});

  final VoidCallback? onGoToLogin;

  @override
  Widget build(BuildContext context) {
    if (onGoToLogin == null) return const SizedBox.shrink();
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Already have an account? ',
          style: TextStyle(fontSize: 14, color: _Palette.inkSoft),
        ),
        TextButton(
          onPressed: onGoToLogin,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            minimumSize: const Size(0, 0),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            foregroundColor: _Palette.primary,
          ),
          child: const Text(
            'Log in',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          ),
        ),
      ],
    );
  }
}
