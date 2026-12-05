import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../models/models.dart';

class AuthCancelled implements Exception {
  const AuthCancelled();
}

class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Abstraction over the identity provider so BLoCs can be unit-tested.
abstract interface class AuthService {
  DeviceOwner? get currentUser;
  Future<DeviceOwner> signInWithGoogle();
  Future<void> signOut();
}

/// Google Sign-In (Credential Manager on Android) -> Firebase Authentication.
class FirebaseAuthService implements AuthService {
  FirebaseAuthService({FirebaseAuth? auth, GoogleSignIn? google})
      : _auth = auth ?? FirebaseAuth.instance,
        _google = google ?? GoogleSignIn.instance;

  final FirebaseAuth _auth;
  final GoogleSignIn _google;
  Future<void>? _init;

  Future<void> _ensureInit() => _init ??= _google.initialize();

  @override
  DeviceOwner? get currentUser => _map(_auth.currentUser);

  @override
  Future<DeviceOwner> signInWithGoogle() async {
    await _ensureInit();
    try {
      final account = await _google.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw const AuthFailure('Google did not return an ID token.');
      }
      final cred = await _auth.signInWithCredential(
        GoogleAuthProvider.credential(idToken: idToken),
      );
      final owner = _map(cred.user);
      if (owner == null) throw const AuthFailure('Sign-in failed.');
      return owner;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const AuthCancelled();
      }
      throw AuthFailure(e.description ?? 'Google sign-in failed (${e.code.name}).');
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(e.message ?? 'Firebase sign-in failed (${e.code}).');
    }
  }

  @override
  Future<void> signOut() async {
    await _ensureInit();
    await Future.wait([_google.signOut(), _auth.signOut()]);
  }

  static DeviceOwner? _map(User? u) => u == null
      ? null
      : DeviceOwner(
          uid: u.uid,
          email: u.email ?? '',
          displayName: u.displayName ?? u.email ?? 'Owner',
          photoUrl: u.photoURL,
        );
}
