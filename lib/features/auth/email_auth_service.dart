import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class EmailAuthService {
  EmailAuthService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  Future<UserCredential> signIn({
    required String email,
    required String password,
  }) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );

    final user = cred.user;
    if (user != null) {
      await _upsertUserDoc(user);
    }

    return cred;
  }

  Future<UserCredential> register({
    required String email,
    required String password,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    final user = cred.user;
    if (user != null) {
      // ✅ Send verification email
      await user.sendEmailVerification();

      // ✅ Create user doc
      await _upsertUserDoc(user, isNew: true);

      // ✅ IMPORTANT: DO NOT SIGN OUT HERE.
      // We WANT the user to remain signed in so the app shows VerifyEmailScreen
      // and stays there until the email is verified.
    }

    return cred;
  }

  Future<void> sendPasswordReset(String email) {
    return _auth.sendPasswordResetEmail(email: email);
  }

  Future<void> resendVerificationEmail() async {
    final user = _auth.currentUser;
    if (user == null) return;
    if (user.emailVerified) return;
    await user.sendEmailVerification();
  }

  Future<void> _upsertUserDoc(User user, {bool isNew = false}) async {
    final ref = _db.collection('users').doc(user.uid);

    final data = <String, dynamic>{
      'uid': user.uid,
      'email': user.email,
      'displayName': user.displayName,
      'photoURL': user.photoURL,
      'providerIds': user.providerData.map((p) => p.providerId).toList(),
      'lastLogin': FieldValue.serverTimestamp(),
    };

    if (isNew) {
      data['createdAt'] = FieldValue.serverTimestamp();
    }

    await ref.set(data, SetOptions(merge: true));
  }

  static bool isOfflineError(Object e) {
    if (e is SocketException) return true;
    if (e is FirebaseAuthException) return e.code == 'network-request-failed';
    return false;
  }
}
