import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../data/models/user_model.dart';

/// Service for handling authentication operations
/// Provides methods for Email/Password, Google, and Facebook authentication
class AuthService {
  final fb.FirebaseAuth _auth = fb.FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  /// Get current Firebase User (fb.User)
  fb.User? get currentFirebaseUser => _auth.currentUser;

  /// Get current app User (model.User)
  User? get currentUserModel {
    final fb.User? firebaseUser = _auth.currentUser;
    return firebaseUser != null ? User.fromFirebaseUser(firebaseUser) : null;
  }

  /// Sign in with email and password
  Future<User?> signInWithEmail(String email, String password) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final fb.User? firebaseUser = credential.user;
      return firebaseUser != null ? User.fromFirebaseUser(firebaseUser) : null;
    } on fb.FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw 'An error occurred: ${e.toString()}';
    }
  }

  /// Register with email and password
  Future<User?> registerWithEmail(String email, String password) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final fb.User? firebaseUser = credential.user;
      if (firebaseUser != null) {
        final user = User.fromFirebaseUser(firebaseUser);
        await _saveUserToFirestore(user);
        return user;
      }

      return null;
    } on fb.FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw 'An error occurred: ${e.toString()}';
    }
  }

  /// Sign in with Google
  Future<User?> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null;

      final GoogleSignInAuthentication googleAuth =
      await googleUser.authentication;

      final credential = fb.GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCredential = await _auth.signInWithCredential(credential);
      final fb.User? firebaseUser = userCredential.user;

      if (firebaseUser != null) {
        final user = User.fromFirebaseUser(firebaseUser);

        if (userCredential.additionalUserInfo?.isNewUser ?? false) {
          await _saveUserToFirestore(user);
        }
        return user;
      }

      return null;
    } catch (e) {
      throw 'Google sign-in failed: ${e.toString()}';
    }
  }

  /// Sign in with Facebook
  Future<User?> signInWithFacebook() async {
    try {
      final LoginResult result = await FacebookAuth.instance.login();

      if (result.status != LoginStatus.success) {
        throw 'Facebook sign-in was cancelled or failed';
      }

      final fb.OAuthCredential facebookCredential =
      fb.FacebookAuthProvider.credential(result.accessToken!.tokenString);

      final userCredential = await _auth.signInWithCredential(facebookCredential);
      final fb.User? firebaseUser = userCredential.user;

      if (firebaseUser != null) {
        final user = User.fromFirebaseUser(firebaseUser);

        if (userCredential.additionalUserInfo?.isNewUser ?? false) {
          await _saveUserToFirestore(user);
        }
        return user;
      }

      return null;
    } catch (e) {
      throw 'Facebook sign-in failed: ${e.toString()}';
    }
  }

  /// Sign out
  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
      await FacebookAuth.instance.logOut();
      await _auth.signOut();
    } catch (e) {
      throw 'Sign out failed: ${e.toString()}';
    }
  }

  /// Stream of auth state changes (returns app User model)
  Stream<User?> authStateChanges() {
    return _auth.authStateChanges().map((fb.User? firebaseUser) {
      return firebaseUser != null ? User.fromFirebaseUser(firebaseUser) : null;
    });
  }

  /// Save user information to Firestore
  Future<void> _saveUserToFirestore(User user) async {
    try {
      final userDoc = _firestore.collection('users').doc(user.uid);
      final userData = user.toFirestore();
      userData['createdAt'] = DateTime.now().toIso8601String();

      await userDoc.set(userData, SetOptions(merge: true));
    } catch (e) {
      print('Error saving user to Firestore: $e');
    }
  }

  /// Handle Firebase Auth exceptions
  String _handleAuthException(fb.FirebaseAuthException e) {
    switch (e.code) {
      case 'weak-password':
        return 'The password provided is too weak.';
      case 'email-already-in-use':
        return 'An account already exists for that email.';
      case 'invalid-email':
        return 'The email address is invalid.';
      case 'user-not-found':
        return 'No user found for that email.';
      case 'wrong-password':
        return 'Wrong password provided.';
      case 'user-disabled':
        return 'This user account has been disabled.';
      case 'too-many-requests':
        return 'Too many requests. Please try again later.';
      case 'operation-not-allowed':
        return 'This operation is not allowed.';
      default:
        return 'Authentication failed: ${e.message ?? 'Unknown error'}';
    }
  }
}
