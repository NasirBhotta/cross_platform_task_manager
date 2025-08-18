import 'package:firebase_auth/firebase_auth.dart';
import 'package:get_it/get_it.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../services/firebase_service.dart';

abstract class AuthRepository {
  Stream<User?> authStateChanges();
  Future<User?> currentUser();
  Future<User?> signInWithEmail(String email, String password);
  Future<User?> signUpWithEmail(
    String email,
    String password, {
    String? displayName,
  });
  Future<void> signOut();
  Future<void> resetPassword(String email);
  Future<User?> signInWithGoogle();
}

class FirebaseAuthRepository implements AuthRepository {
  final FirebaseService _firebaseService = GetIt.instance<FirebaseService>();

  @override
  Stream<User?> authStateChanges() => _firebaseService.auth.authStateChanges();

  @override
  Future<User?> currentUser() async => _firebaseService.auth.currentUser;

  @override
  Future<User?> signInWithEmail(String email, String password) async {
    final cred = await _firebaseService.auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    return cred.user;
  }

  @override
  Future<User?> signUpWithEmail(
    String email,
    String password, {
    String? displayName,
  }) async {
    final cred = await _firebaseService.auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    if (displayName != null && cred.user != null) {
      await cred.user!.updateDisplayName(displayName);
    }
    return cred.user;
  }

  @override
  Future<void> signOut() async {
    await _firebaseService.auth.signOut();
  }

  @override
  Future<void> resetPassword(String email) async {
    await _firebaseService.auth.sendPasswordResetEmail(email: email);
  }

  @override
  Future<User?> signInWithGoogle() async {
    try {
      final GoogleSignIn googleSignIn = GoogleSignIn();
      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
      if (googleUser == null) return null;

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCredential = await _firebaseService.auth.signInWithCredential(
        credential,
      );
      return userCredential.user;
    } catch (e) {
      rethrow;
    }
  }
}
