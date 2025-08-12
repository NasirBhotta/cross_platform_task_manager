import 'package:equatable/equatable.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

class AuthCheckRequested extends AuthEvent {}

class EmailSignInRequested extends AuthEvent {
  final String email;
  final String password;
  const EmailSignInRequested(this.email, this.password);
}

class EmailSignUpRequested extends AuthEvent {
  final String email;
  final String password;
  final String? displayName;
  const EmailSignUpRequested(this.email, this.password, {this.displayName});
}

class GoogleSignInRequested extends AuthEvent {}

class PasswordResetRequested extends AuthEvent {
  final String email;
  const PasswordResetRequested(this.email);
}

class SignOutRequested extends AuthEvent {}
