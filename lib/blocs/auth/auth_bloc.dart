import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';
import '../../data/services/auth_service.dart';

// ---------------- Events ----------------
sealed class AuthEvent extends Equatable {
  const AuthEvent();
  @override
  List<Object?> get props => [];
}

final class AuthStarted extends AuthEvent {
  const AuthStarted();
}

final class AuthSignInRequested extends AuthEvent {
  const AuthSignInRequested();
}

final class AuthSignOutRequested extends AuthEvent {
  const AuthSignOutRequested();
}

// ---------------- State ----------------
enum AuthStatus { unknown, unauthenticated, authenticating, authenticated }

final class AuthState extends Equatable {
  const AuthState._(this.status, {this.owner, this.error});
  const AuthState.unknown() : this._(AuthStatus.unknown);
  const AuthState.unauthenticated([String? error])
      : this._(AuthStatus.unauthenticated, error: error);
  const AuthState.authenticating() : this._(AuthStatus.authenticating);
  const AuthState.authenticated(DeviceOwner owner)
      : this._(AuthStatus.authenticated, owner: owner);

  final AuthStatus status;
  final DeviceOwner? owner;
  final String? error;

  @override
  List<Object?> get props => [status, owner, error];
}

// ---------------- Bloc ----------------
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(this._repo) : super(const AuthState.unknown()) {
    on<AuthStarted>(_onStarted);
    on<AuthSignInRequested>(_onSignIn);
    on<AuthSignOutRequested>(_onSignOut);
  }

  final AuthRepository _repo;

  Future<void> _onStarted(AuthStarted e, Emitter<AuthState> emit) async {
    try {
      final owner = await _repo.restoreSession();
      emit(owner == null
          ? const AuthState.unauthenticated()
          : AuthState.authenticated(owner));
    } catch (_) {
      emit(const AuthState.unauthenticated());
    }
  }

  Future<void> _onSignIn(AuthSignInRequested e, Emitter<AuthState> emit) async {
    if (state.status == AuthStatus.authenticating) return;
    emit(const AuthState.authenticating());
    try {
      emit(AuthState.authenticated(await _repo.signIn()));
    } on AuthCancelled {
      emit(const AuthState.unauthenticated());
    } on NotDeviceOwner catch (err) {
      emit(AuthState.unauthenticated(err.toString()));
    } on AuthFailure catch (err) {
      emit(AuthState.unauthenticated(err.message));
    } catch (_) {
      emit(const AuthState.unauthenticated(
          'Something went wrong. Check your connection and try again.'));
    }
  }

  Future<void> _onSignOut(AuthSignOutRequested e, Emitter<AuthState> emit) async {
    await _repo.signOut();
    emit(const AuthState.unauthenticated());
  }
}
