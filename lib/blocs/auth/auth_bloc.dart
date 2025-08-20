import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../repositories/auth_repository.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository authRepository;
  StreamSubscription? _authSub;

  AuthBloc({required this.authRepository}) : super(AuthInitial()) {
    on<AuthCheckRequested>(_onCheck);
    on<EmailSignInRequested>(_onEmailSignIn);
    on<EmailSignUpRequested>(_onEmailSignUp);
    on<GoogleSignInRequested>(_onGoogleSignIn);
    on<PasswordResetRequested>(_onPasswordReset);
    on<SignOutRequested>(_onSignOut);

    _authSub = authRepository.authStateChanges().listen((user) {
      if (user != null) {
        add(AuthCheckRequested());
      } else {
        add(AuthCheckRequested());
      }
    });
  }

  Future<void> _onCheck(
    AuthCheckRequested event,
    Emitter<AuthState> emit,
  ) async {
    final user = await authRepository.currentUser();
    if (user == null) {
      emit(Unauthenticated());
    } else {
      emit(Authenticated(uid: user.uid, displayName: user.displayName));
    }
  }

  Future<void> _onEmailSignIn(
    EmailSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      final user = await authRepository.signInWithEmail(
        event.email,
        event.password,
      );
      if (user == null) {
        emit(const AuthFailure('Failed to sign in'));
      } else {
        emit(Authenticated(uid: user.uid, displayName: user.displayName));
      }
    } catch (e) {
      emit(AuthFailure(e.toString()));
    }
  }

  Future<void> _onEmailSignUp(
    EmailSignUpRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      final user = await authRepository.signUpWithEmail(
        event.email,
        event.password,
        displayName: event.displayName,
      );
      if (user == null) {
        emit(const AuthFailure('Failed to sign up'));
      } else {
        emit(Authenticated(uid: user.uid, displayName: user.displayName));
      }
    } catch (e) {
      emit(AuthFailure(e.toString()));
    }
  }

  Future<void> _onGoogleSignIn(
    GoogleSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      final user = await authRepository.signInWithGoogle();
      if (user == null) {
        emit(const AuthFailure('Failed to sign in with Google'));
      } else {
        emit(Authenticated(uid: user.uid, displayName: user.displayName));
      }
    } catch (e) {
      emit(AuthFailure(e.toString()));
    }
  }

  Future<void> _onPasswordReset(
    PasswordResetRequested event,
    Emitter<AuthState> emit,
  ) async {
    try {
      await authRepository.resetPassword(event.email);
    } catch (_) {}
  }

  Future<void> _onSignOut(
    SignOutRequested event,
    Emitter<AuthState> emit,
  ) async {
    await authRepository.signOut();

    emit(Unauthenticated());
  }

  @override
  Future<void> close() async {
    await _authSub?.cancel();
    return super.close();
  }
}
