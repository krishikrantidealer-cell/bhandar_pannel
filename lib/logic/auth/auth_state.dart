import 'package:equatable/equatable.dart';
import '../../core/network/admin_session_socket.dart';
import '../../data/models/user_model.dart';

enum AuthStatus {
  initial,
  checking,
  loading,
  authenticated,
  unauthenticated,
}

class AuthState extends Equatable {
  final AuthStatus status;
  final UserModel? currentUser;
  final String? errorMessage;
  final bool isSessionRecoverable;
  final AdminSocketStatus socketStatus;

  const AuthState({
    this.status = AuthStatus.initial,
    this.currentUser,
    this.errorMessage,
    this.isSessionRecoverable = false,
    this.socketStatus = AdminSocketStatus.disconnected,
  });

  bool get isInitializing =>
      status == AuthStatus.initial || status == AuthStatus.checking;

  bool get isAuthenticated =>
      status == AuthStatus.authenticated &&
      currentUser != null &&
      currentUser!.isAdmin;

  AuthState copyWith({
    AuthStatus? status,
    UserModel? currentUser,
    bool clearUser = false,
    String? errorMessage,
    bool clearError = false,
    bool? isSessionRecoverable,
    AdminSocketStatus? socketStatus,
  }) {
    return AuthState(
      status: status ?? this.status,
      currentUser: clearUser ? null : (currentUser ?? this.currentUser),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isSessionRecoverable: isSessionRecoverable ?? this.isSessionRecoverable,
      socketStatus: socketStatus ?? this.socketStatus,
    );
  }

  @override
  List<Object?> get props =>
      [status, currentUser, errorMessage, isSessionRecoverable, socketStatus];
}
