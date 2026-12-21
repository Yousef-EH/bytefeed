import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_user.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  // Sign in using email and password.
  Future<UserCredential> signIn({
    required String email,
    required String password,
  }) {
    return _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  // Create a new Firebase Authentication account.
  Future<UserCredential> register({
    required String email,
    required String password,
  }) {
    return _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  // Create a Firestore profile without overwriting existing user data.
  Future<void> createUserDocument(User user) async {
    final userReference = _firestore.collection('users').doc(user.uid);

    await _firestore.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(userReference);

      if (snapshot.exists) {
        return;
      }

      transaction.set(userReference, <String, dynamic>{
        'email': user.email ?? '',
        'displayName': user.displayName,
        'photoUrl': user.photoURL,
        'createdAt': FieldValue.serverTimestamp(),
        'favoritesCount': 0,
      });
    });
  }

  // Watch the user's profile document for live profile updates.
  Stream<AppUser?> watchUserProfile(String uid) {
    return _firestore
        .collection('users')
        .doc(uid)
        .snapshots()
        .map((snapshot) {
      final data = snapshot.data();

      if (data == null) {
        return null;
      }

      return AppUser.fromMap(uid, data);
    });
  }

  // Sign out the current user.
  Future<void> signOut() {
    return _auth.signOut();
  }

  // Convert Firebase errors into understandable messages.
  static String friendlyMessage(FirebaseAuthException exception) {
    switch (exception.code) {
      case 'invalid-credential':
      case 'invalid-login-credentials':
      case 'wrong-password':
      case 'user-not-found':
        return 'Incorrect email or password.';

      case 'email-already-in-use':
        return 'This email is already registered. Please sign in.';

      case 'weak-password':
        return 'Your password is too weak. Use at least 6 characters.';

      case 'invalid-email':
        return 'Please enter a valid email address.';

      case 'user-disabled':
        return 'This account has been disabled.';

      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';

      case 'network-request-failed':
        return 'No internet connection. Check your network and try again.';

      case 'operation-not-allowed':
        return 'Email and password authentication is not enabled.';

      case 'missing-password':
        return 'Please enter your password.';

      case 'invalid-api-key':
        return 'Firebase configuration error. Check your project settings.';

      default:
        return 'Authentication failed. Please try again.';
    }
  }
}