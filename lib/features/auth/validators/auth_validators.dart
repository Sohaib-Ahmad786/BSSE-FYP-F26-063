// lib/features/auth/validators/auth_validators.dart

/// Reusable field validators for Toddl-AR authentication screens.
///
/// All methods return `null` when the value is valid, or a user-facing
/// error string when it is not — matching Flutter's `FormFieldValidator`
/// contract so they can be passed directly to `TextFormField.validator`.
class AuthValidators {
  AuthValidators._(); // static-only utility class

  // ---------------------------------------------------------------------
  // Names
  // ---------------------------------------------------------------------

  /// First / last name: required, trimmed, non-empty.
  /// Deliberately permissive — accepts international names and Unicode.
  static String? name(String? value, {String label = 'This field'}) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return '$label is required.';
    }
    if (trimmed.length < 2) {
      return '$label must be at least 2 characters.';
    }
    return null;
  }

  // ---------------------------------------------------------------------
  // Email
  // ---------------------------------------------------------------------

  /// Reasonable email syntax check. Not RFC-5322 exhaustive, but strict
  /// enough to catch typos while accepting any valid provider (Gmail,
  /// Outlook, company domains, etc.). Does NOT restrict to Gmail.

  static final RegExp _emailRegex = RegExp(
    r"^[a-zA-Z0-9.!#$%&'*+/=?^_`{|}~-]+"
    r"@[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?"
    r"(?:\.[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?)+$",
  );

  static String? email(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return 'Email address is required.';
    }
    if (trimmed.contains(' ')) {
      return 'Email address cannot contain spaces.';
    }
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Please enter a valid email address.';
    }
    return null;
  }

  // ---------------------------------------------------------------------
  // Password
  // ---------------------------------------------------------------------

  /// Local password policy for Toddl-AR.
  ///
  /// Firebase only requires 6 characters, but for a parent account that
  /// manages child data we require 8+ with mixed character classes.
  /// The password value is never trimmed or modified.
  static const int minPasswordLength = 8;

  static String? password(String? value) {
    final pw = value ?? '';
    if (pw.isEmpty) {
      return 'Password is required.';
    }
    if (pw.length < minPasswordLength) {
      return 'Password must be at least $minPasswordLength characters.';
    }
    if (!RegExp(r'[A-Z]').hasMatch(pw)) {
      return 'Add at least one uppercase letter.';
    }
    if (!RegExp(r'[a-z]').hasMatch(pw)) {
      return 'Add at least one lowercase letter.';
    }
    if (!RegExp(r'[0-9]').hasMatch(pw)) {
      return 'Add at least one number.';
    }
    if (!RegExp(r'[^A-Za-z0-9]').hasMatch(pw)) {
      return 'Add at least one special character (e.g. ! @ # \$).';
    }
    return null;
  }

  /// Confirm password must exactly match the password field.
  static String? confirmPassword(String? value, String originalPassword) {
    final pw = value ?? '';
    if (pw.isEmpty) {
      return 'Please re-enter your password.';
    }
    if (pw != originalPassword) {
      return 'Passwords do not match.';
    }
    return null;
  }

  // ---------------------------------------------------------------------
  // Password strength (0–4, for the UI meter — not for validation)
  // ---------------------------------------------------------------------

  /// Returns how many of the four strength rules the password satisfies.
  /// Used only to color/animate the strength bar; actual validity is
  /// enforced by [password] above.
  static int passwordStrength(String password) {
    if (password.isEmpty) return 0;
    var score = 0;
    if (password.length >= minPasswordLength) score++;
    if (RegExp(r'[A-Z]').hasMatch(password) &&
        RegExp(r'[a-z]').hasMatch(password)) {
      score++;
    }
    if (RegExp(r'[0-9]').hasMatch(password)) score++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(password)) score++;
    return score;
  }
}
