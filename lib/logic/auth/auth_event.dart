import 'package:equatable/equatable.dart';
import '../../core/network/admin_session_socket.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

class CheckAuthStatus extends AuthEvent {
  const CheckAuthStatus();
}

class LoginSubmitted extends AuthEvent {
  final String identifier;
  final String password;
  final bool rememberMe;

  const LoginSubmitted({
    required this.identifier,
    required this.password,
    this.rememberMe = true,
  });

  @override
  List<Object?> get props => [identifier, password, rememberMe];
}

class LogoutRequested extends AuthEvent {
  const LogoutRequested();
}

class AuthSessionExpired extends AuthEvent {
  const AuthSessionExpired();
}

class AdminPasswordChanged extends AuthEvent {
  const AdminPasswordChanged();
}

class AuthSocketStatusChanged extends AuthEvent {
  final AdminSocketStatus status;
  const AuthSocketStatusChanged(this.status);

  @override
  List<Object?> get props => [status];
}

class AuthSocketRetryRequested extends AuthEvent {
  const AuthSocketRetryRequested();
}

class AuthBaseUrlChanged extends AuthEvent {
  const AuthBaseUrlChanged();
}
