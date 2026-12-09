import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AppUser {
  const AppUser({required this.uid, required this.email, this.name});

  final String uid;
  final String email;
  final String? name;
}

final currentUserProvider = StreamProvider<AppUser?>(
  (ref) => FirebaseAuth.instance.userChanges().map(
    (user) => user == null
        ? null
        : AppUser(
            uid: user.uid,
            email: user.email ?? '',
            name: user.displayName,
          ),
  ),
);

final accountProvider = Provider<Account>(
  (ref) => Account(FirebaseAuth.instance, FirebaseFirestore.instance),
);

class AccountException implements Exception {
  const AccountException(this.message);

  final String message;

  @override
  String toString() => message;
}

class Account {
  const Account(this._auth, this._db);

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  Future<void> signIn({required String email, required String password}) =>
      _guard(
        () => _auth.signInWithEmailAndPassword(
          email: email.trim(),
          password: password,
        ),
      );

  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) => _guard(() async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user!;
    await user.updateDisplayName(name.trim());
    await _db.collection('users').doc(user.uid).set({
      'name': name.trim(),
      'email': user.email,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await user.reload();
  });

  Future<void> sendPasswordReset(String email) =>
      _guard(() => _auth.sendPasswordResetEmail(email: email.trim()));

  Future<void> signOut() => _auth.signOut();

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on FirebaseAuthException catch (error) {
      throw AccountException(_message(error.code));
    } on FirebaseException catch (error) {
      throw AccountException(error.message ?? 'something went wrong.');
    }
  }

  static String _message(String code) => switch (code) {
    'invalid-email' => "that email address doesn't look right.",
    'user-disabled' => 'this account has been turned off.',
    'user-not-found' ||
    'wrong-password' ||
    'invalid-credential' => 'wrong email or password.',
    'email-already-in-use' => 'there is already an account with that email.',
    'weak-password' => 'pick a password with at least 6 characters.',
    'missing-password' => 'enter a password.',
    'network-request-failed' => 'no connection. try again when online.',
    'too-many-requests' => 'too many tries. wait a moment and try again.',
    _ => 'something went wrong ($code).',
  };
}
