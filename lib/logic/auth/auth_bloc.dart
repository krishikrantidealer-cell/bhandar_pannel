import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/auth/session_token_store.dart';
import '../../core/network/admin_session_socket.dart';
import '../../core/network/api_client.dart';
import '../../data/repositories/bhandar_repository.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  static const String prefUserKey = 'bhandar_admin_user';
  static const String prefTokenKey = 'bhandar_admin_token';
  static const String prefRememberMeKey = 'bhandar_admin_remember_me';
  static const String prefIdentifierKey = 'bhandar_admin_identifier';

  final BhandarRepository repository;
  final SharedPreferences? _providedPrefs;
  final AdminSessionSocket _sessionSocket;
  StreamSubscription<AdminSocketStatus>? _socketStatusSub;

  AuthBloc({
    required this.repository,
    SharedPreferences? prefs,
    AdminSessionSocket? sessionSocket,
  })  : _providedPrefs = prefs,
        _sessionSocket = sessionSocket ?? AdminSessionSocket(),
        super(const AuthState()) {
    _sessionSocket.onSessionRevoked = () {
      if (!isClosed) add(const AuthSessionExpired());
    };
    _socketStatusSub = _sessionSocket.statusStream.listen((socketStatus) {
      if (!isClosed) add(AuthSocketStatusChanged(socketStatus));
    });

    on<CheckAuthStatus>(_onCheckAuthStatus);
    on<LoginSubmitted>(_onLoginSubmitted);
    on<LogoutRequested>(_onLogoutRequested);
    on<AuthSessionExpired>(_onAuthSessionExpired);
    on<AdminPasswordChanged>(_onAdminPasswordChanged);
    on<AuthSocketStatusChanged>(_onAuthSocketStatusChanged);
    on<AuthSocketRetryRequested>(_onAuthSocketRetryRequested);
    on<AuthBaseUrlChanged>(_onAuthBaseUrlChanged);
    add(const CheckAuthStatus());
  }

  void _connectSocket(String token) {
    if (token.isEmpty) return;
    _sessionSocket.connect(baseUrl: repository.apiBaseUrl, token: token);
  }

  void _disconnectSocket() {
    _sessionSocket.disconnect();
  }

  Stream<String> get resourceChangedStream =>
      _sessionSocket.resourceChangedStream;

  @override
  Future<void> close() async {
    await _socketStatusSub?.cancel();
    _sessionSocket.dispose();
    return super.close();
  }

  Future<SharedPreferences> _prefs() async =>
      _providedPrefs ?? await SharedPreferences.getInstance();

  Future<void> _clearSavedSession({required bool clearRememberMe}) async {
    repository.setAuthToken(null);
    SessionTokenStore.clear(prefTokenKey);
    try {
      final prefs = await _prefs();
      await prefs.remove(prefUserKey);
      await prefs.remove(prefTokenKey);
      await prefs.remove(prefIdentifierKey);
      if (clearRememberMe) await prefs.remove(prefRememberMeKey);
    } catch (_) {}
  }

  Future<void> _onCheckAuthStatus(
      CheckAuthStatus event, Emitter<AuthState> emit) async {
    late final SharedPreferences prefs;
    try {
      prefs = await _prefs();
    } catch (_) {
      final sessionToken = SessionTokenStore.read(prefTokenKey);
      if (sessionToken == null || sessionToken.isEmpty) {
        repository.setAuthToken(null);
        emit(const AuthState(
          status: AuthStatus.unauthenticated,
          errorMessage:
              'Could not load the saved admin session. Please sign in again.',
        ));
        return;
      }
      await _validateRestoredToken(sessionToken, null, emit);
      return;
    }
    final rememberMe = prefs.getBool(prefRememberMeKey) ?? false;
    final persistedToken = rememberMe ? prefs.getString(prefTokenKey) : null;
    final sessionToken = SessionTokenStore.read(prefTokenKey);
    final token = (persistedToken != null && persistedToken.isNotEmpty)
        ? persistedToken
        : sessionToken;
    if (token == null || token.isEmpty) {
      _disconnectSocket();
      await _clearSavedSession(clearRememberMe: false);
      emit(const AuthState(status: AuthStatus.unauthenticated));
      return;
    }

    await _validateRestoredToken(token, prefs, emit);
  }

  Future<void> _validateRestoredToken(
    String token,
    SharedPreferences? prefs,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthState(status: AuthStatus.checking));
    repository.setAuthToken(token);
    try {
      final user = await repository.getAdminSession();
      if (!user.isAdmin || user.id.isEmpty) {
        throw ApiException(
            'This account cannot access the administrator panel.',
            statusCode: 403);
      }
      if (prefs != null) {
        await prefs.remove(prefUserKey);
        await prefs.remove(prefIdentifierKey);
      }
      _connectSocket(user.token ?? token);
      emit(AuthState(
        status: AuthStatus.authenticated,
        currentUser: user,
        socketStatus: _sessionSocket.status,
      ));
    } catch (error) {
      _disconnectSocket();
      final isConfirmedInvalid = error is ApiException &&
          (error.statusCode == 401 || error.statusCode == 403);
      if (isConfirmedInvalid) {
        await _clearSavedSession(clearRememberMe: true);
        emit(AuthState(
          status: AuthStatus.unauthenticated,
          errorMessage: error.statusCode == 401
              ? null
              : 'This account cannot access the administrator panel.',
        ));
      } else {
        emit(const AuthState(
          status: AuthStatus.unauthenticated,
          isSessionRecoverable: true,
          errorMessage:
              'Backend is temporarily unavailable. Your remembered session was preserved.',
        ));
      }
    }
  }

  Future<void> _onLoginSubmitted(
      LoginSubmitted event, Emitter<AuthState> emit) async {
    _disconnectSocket();
    repository.setAuthToken(null);
    emit(const AuthState(status: AuthStatus.loading));
    try {
      final user = await repository.login(
        identifier: event.identifier,
        password: event.password,
        rememberMe: event.rememberMe,
      );
      if (!user.isAdmin || user.token == null || user.token!.isEmpty) {
        repository.setAuthToken(null);
        emit(const AuthState(
          status: AuthStatus.unauthenticated,
          errorMessage: 'This account cannot access the administrator panel.',
        ));
        return;
      }

      final prefs = await _prefs();
      await prefs.setBool(prefRememberMeKey, event.rememberMe);
      await prefs.remove(prefUserKey);
      await prefs.remove(prefIdentifierKey);
      if (event.rememberMe) {
        await prefs.setString(prefTokenKey, user.token!);
        SessionTokenStore.clear(prefTokenKey);
      } else {
        await prefs.remove(prefTokenKey);
        SessionTokenStore.write(prefTokenKey, user.token!);
      }
      _connectSocket(user.token!);
      emit(AuthState(
        status: AuthStatus.authenticated,
        currentUser: user,
        socketStatus: _sessionSocket.status,
      ));
    } catch (error) {
      repository.setAuthToken(null);
      final message = error is ApiException
          ? error.message
          : error.toString().replaceFirst('Exception: ', '');
      emit(
          AuthState(status: AuthStatus.unauthenticated, errorMessage: message));
    }
  }

  Future<void> _onLogoutRequested(
      LogoutRequested event, Emitter<AuthState> emit) async {
    _disconnectSocket();
    try {
      await repository.logoutAdmin();
    } catch (_) {
      // Clear the local session even when the server cannot be reached.
    }
    await _clearSavedSession(clearRememberMe: true);
    emit(const AuthState(status: AuthStatus.unauthenticated));
  }

  Future<void> _onAuthSessionExpired(
      AuthSessionExpired event, Emitter<AuthState> emit) async {
    if (state.isInitializing) return;
    _disconnectSocket();
    await _clearSavedSession(clearRememberMe: true);
    emit(const AuthState(
      status: AuthStatus.unauthenticated,
      errorMessage: 'Your admin session expired. Please sign in again.',
    ));
  }

  Future<void> _onAdminPasswordChanged(
      AdminPasswordChanged event, Emitter<AuthState> emit) async {
    _disconnectSocket();
    await _clearSavedSession(clearRememberMe: true);
    emit(const AuthState(
      status: AuthStatus.unauthenticated,
      errorMessage: 'Password changed. Sign in with your new password.',
    ));
  }

  void _onAuthSocketStatusChanged(
      AuthSocketStatusChanged event, Emitter<AuthState> emit) {
    if (!state.isAuthenticated) return;
    emit(state.copyWith(socketStatus: event.status));
  }

  void _onAuthSocketRetryRequested(
      AuthSocketRetryRequested event, Emitter<AuthState> emit) {
    if (!state.isAuthenticated) return;
    _sessionSocket.retryNow();
  }

  void _onAuthBaseUrlChanged(
      AuthBaseUrlChanged event, Emitter<AuthState> emit) {
    final token = state.currentUser?.token;
    if (!state.isAuthenticated || token == null || token.isEmpty) return;
    _connectSocket(token);
  }
}
