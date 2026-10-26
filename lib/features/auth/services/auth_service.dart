// lib/features/auth/services/auth_service.dart

import 'package:firebase_auth/firebase_auth.dart';

/// A typed, user-facing failure for anything that can go wrong during
/// authentication.
class AuthFailure implements Exception {
  final String code;
  final String message;

  const AuthFailure({required this.code, required this.message});

  @override
  String toString() => 'AuthFailure($code): $message';
}

class SignupResult {
  final User user;
  final bool emailVerificationSent;

  const SignupResult({
    required this.user,
    required this.emailVerificationSent,
  });
}

class AuthService {
  AuthService({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  User? get currentUser => _auth.currentUser;

  // -------------------------------------------------------------------
  // Sign up
  // -------------------------------------------------------------------

  Future<SignupResult> createAccount({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
  }) async {
    final trimmedFirst = firstName.trim();
    final trimmedLast = lastName.trim();
    final trimmedEmail = email.trim();
    final displayName = '$trimmedFirst $trimmedLast'.trim();

    UserCredential credential;
    try {
      credential = await _auth.createUserWithEmailAndPassword(
        email: trimmedEmail,
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw _mapException(e);
    }

    final user = credential.user;
    if (user == null) {
      throw const AuthFailure(
        code: 'unknown',
        message: 'Account creation failed. Please try again.',
      );
    }

    try {
      await user.updateDisplayName(displayName);
      await user.reload();
    } catch (_) {}

    var verificationSent = false;
    try {
      await user.sendEmailVerification();
      verificationSent = true;
    } catch (_) {}

    return SignupResult(
      user: _auth.currentUser ?? user,
      emailVerificationSent: verificationSent,
    );
  }

  // -------------------------------------------------------------------
  // Sign in
  // -------------------------------------------------------------------

  Future<User> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AuthFailure(
          code: 'unknown',
          message: 'Sign-in failed. Please try again.',
        );
      }
      return user;
    } on FirebaseAuthException catch (e) {
      throw _mapException(e);
    }
  }

  // -------------------------------------------------------------------
  // Password reset (email)
  // -------------------------------------------------------------------

  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw _mapException(e);
    }
  }

  // -------------------------------------------------------------------
  // Password reset (in-app, action code)
  // -------------------------------------------------------------------

  /// Validates a password-reset action code and returns the account email.
  /// Throws [AuthFailure] if the code is invalid or expired.
  Future<String> verifyPasswordResetCode(String code) async {
    try {
      return await _auth.verifyPasswordResetCode(code);
    } on FirebaseAuthException catch (e) {
      throw _mapException(e);
    }
  }

  /// Completes the password reset with a new password.
  /// Throws [AuthFailure] on invalid/expired code or weak password.
  Future<void> confirmPasswordReset({
    required String code,
    required String newPassword,
  }) async {
    try {
      await _auth.confirmPasswordReset(
        code: code,
        newPassword: newPassword,
      );
    } on FirebaseAuthException catch (e) {
      throw _mapException(e);
    }
  }

  // -------------------------------------------------------------------
  // Email verification
  // -------------------------------------------------------------------

  Future<void> resendVerificationEmail() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthFailure(
        code: 'no-current-user',
        message: 'You are not signed in.',
      );
    }
    try {
      await user.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      throw _mapException(e);
    }
  }

  Future<User?> reloadCurrentUser() async {
    final user = _auth.currentUser;
    if (user == null) return null;

    try {
      await user.reload();
      return _auth.currentUser;
    } on FirebaseAuthException catch (e) {
      throw _mapException(e);
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  // -------------------------------------------------------------------
  // Error mapping
  // -------------------------------------------------------------------

  AuthFailure _mapException(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return const AuthFailure(
          code: 'email-already-in-use',
          message:
          'An account with this email already exists. Try logging in instead.',
        );
      case 'weak-password':
        return const AuthFailure(
          code: 'weak-password',
          message: 'Your password is too weak. Please choose a stronger one.',
        );
      case 'invalid-email':
        return const AuthFailure(
          code: 'invalid-email',
          message: 'That email address doesn\'t look right. Please check it.',
        );
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return const AuthFailure(
          code: 'invalid-credential',
          message: 'The email or password is incorrect.',
        );
      case 'user-disabled':
        return const AuthFailure(
          code: 'user-disabled',
          message: 'This account has been disabled. Please contact support.',
        );
      case 'network-request-failed':
        return const AuthFailure(
          code: 'network-request-failed',
          message:
          'Network error. Please check your connection and try again.',
        );
      case 'too-many-requests':
        return const AuthFailure(
          code: 'too-many-requests',
          message: 'Too many attempts. Please wait a moment and try again.',
        );
      case 'operation-not-allowed':
        return const AuthFailure(
          code: 'operation-not-allowed',
          message:
          'This sign-in method is currently unavailable. Please contact support.',
        );
      case 'missing-email':
        return const AuthFailure(
          code: 'missing-email',
          message: 'Please enter your email address first.',
        );
    // Password-reset action-code specifics:
      case 'expired-action-code':
        return const AuthFailure(
          code: 'expired-action-code',
          message:
          'This reset link has expired. Please request a new one.',
        );
      case 'invalid-action-code':
        return const AuthFailure(
          code: 'invalid-action-code',
          message:
          'This reset link is invalid. Please request a new one.',
        );
      default:
        return const AuthFailure(
          code: 'unknown',
          message: 'Something went wrong. Please try again in a moment.',
        );
    }
  }
}