import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../services/auth_service.dart';

enum AuthStatus {
  unknown,
  loggedIn,
  loggedOut,
}

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();

  static const Duration _requestTimeout = Duration(seconds: 15);

  late final StreamSubscription<User?> _authSubscription;

  AuthStatus _status = AuthStatus.unknown;

  User? _currentUser;

  bool _isLoading = false;

  bool _disposed = false;

  String? _errorMessage;

  String? _profileError;

  int _profileRequestId = 0;

  AuthProvider() {
    _authSubscription = _authService.authStateChanges.listen(
      _onAuthStateChanged,
      onError: _onAuthStateError,
    );
  }

  AuthStatus get status => _status;

  User? get currentUser => _currentUser;

  bool get isLoading => _isLoading;

  String? get errorMessage => _errorMessage;

  String? get profileError => _profileError;

  bool get isLoggedIn => _status == AuthStatus.loggedIn;

  // Listen to Firebase's locally restored authentication session.
  void _onAuthStateChanged(User? user) {
    if (_disposed) return;

    _currentUser = user;
    _profileError = null;

    if (user == null) {
      _status = AuthStatus.loggedOut;
      _profileRequestId++;
    } else {
      _status = AuthStatus.loggedIn;
      _errorMessage = null;
    }

    _notify();
  }

  void _onAuthStateError(Object error) {
    if (_disposed) return;

    _currentUser = _authService.currentUser;

    _status = _currentUser == null ? AuthStatus.loggedOut : AuthStatus.loggedIn;

    _errorMessage = 'Could not check your account. Please try again.';

    _notify();
  }

  // Sign in with an existing account.
  Future<bool> signIn({
    required String email,
    required String password,
  }) {
    return _authenticate(
      () => _authService.signIn(
        email: email,
        password: password,
      ),
    );
  }

  // Register a new account.
  Future<bool> register({
    required String email,
    required String password,
  }) {
    return _authenticate(
      () => _authService.register(
        email: email,
        password: password,
      ),
    );
  }

  // Shared authentication request handling.
  Future<bool> _authenticate(
    Future<UserCredential> Function() request,
  ) async {
    if (_isLoading || _disposed) return false;

    _isLoading = true;
    _errorMessage = null;
    _profileError = null;

    _notify();

    try {
      final credential = await request().timeout(_requestTimeout);

      final user = credential.user;

      if (user == null) {
        _errorMessage = 'Could not retrieve your account.';
        return false;
      }

      if (_disposed) return false;

      _currentUser = user;
      _status = AuthStatus.loggedIn;

      // Profile creation must not block successful authentication.
      unawaited(_ensureUserProfile(user));

      return true;
    } on FirebaseAuthException catch (error) {
      _errorMessage = AuthService.friendlyMessage(error);
      return false;
    } on TimeoutException {
      _errorMessage =
          'The request timed out. Check your connection and try again.';
      return false;
    } catch (error) {
      _errorMessage = 'Something went wrong. Please try again.';

      debugPrint('Authentication error: $error');

      return false;
    } finally {
      _isLoading = false;
      _notify();
    }
  }

  // Ensure that the signed-in user has a Firestore profile.
  Future<void> _ensureUserProfile(User user) async {
    final requestId = ++_profileRequestId;

    try {
      await _authService.createUserDocument(user).timeout(_requestTimeout);

      if (_disposed ||
          requestId != _profileRequestId ||
          _currentUser?.uid != user.uid) {
        return;
      }

      _profileError = null;
    } on FirebaseException catch (error) {
      if (_disposed ||
          requestId != _profileRequestId ||
          _currentUser?.uid != user.uid) {
        return;
      }

      switch (error.code) {
        case 'permission-denied':
          _profileError = 'Profile access denied. Check your Firestore rules.';
          break;

        case 'unavailable':
          _profileError =
              'Profile could not sync. Check your internet connection.';
          break;

        default:
          _profileError = 'Could not save your profile. Please retry.';
      }

      debugPrint('Firestore profile error: ${error.code}');
    } on TimeoutException {
      if (_disposed ||
          requestId != _profileRequestId ||
          _currentUser?.uid != user.uid) {
        return;
      }

      _profileError = 'Profile synchronization timed out. Please retry.';
    } catch (error) {
      if (_disposed ||
          requestId != _profileRequestId ||
          _currentUser?.uid != user.uid) {
        return;
      }

      _profileError = 'Could not save your profile. Please retry.';

      debugPrint('Profile creation error: $error');
    }

    _notify();
  }

  Future<void> retryProfileCreation() async {
    final user = _currentUser;

    if (user == null || _disposed) return;

    _profileError = null;
    _notify();

    await _ensureUserProfile(user);
  }

  // Sign out and return to the login screen.
  Future<void> signOut() async {
    if (_isLoading || _disposed) return;

    _isLoading = true;
    _errorMessage = null;

    _notify();

    try {
      await _authService.signOut();

      _currentUser = null;
      _status = AuthStatus.loggedOut;
      _profileError = null;
      _profileRequestId++;
    } on FirebaseAuthException catch (error) {
      _errorMessage = AuthService.friendlyMessage(error);
    } catch (error) {
      _errorMessage = 'Could not sign out. Please try again.';

      debugPrint('Sign out error: $error');
    } finally {
      _isLoading = false;
      _notify();
    }
  }

  void clearError() {
    if (_errorMessage == null) return;

    _errorMessage = null;
    _notify();
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _profileRequestId++;

    unawaited(_authSubscription.cancel());

    super.dispose();
  }
}
