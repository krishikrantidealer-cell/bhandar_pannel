import 'dart:async';
import 'dart:convert';
import 'package:bhandar_pannel/core/network/admin_session_socket.dart';
import 'package:bhandar_pannel/core/network/api_client.dart';
import 'package:bhandar_pannel/data/repositories/bhandar_repository.dart';
import 'package:bhandar_pannel/logic/auth/auth_bloc.dart';
import 'package:bhandar_pannel/logic/auth/auth_event.dart';
import 'package:bhandar_pannel/logic/auth/auth_state.dart';
import 'package:bhandar_pannel/services/bhandar_api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stream_channel/stream_channel.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class _FakeWebSocketSink implements WebSocketSink {
  final StreamSink<dynamic> _sink;
  final void Function(int? closeCode, String? closeReason) onClose;
  _FakeWebSocketSink(this._sink, this.onClose);

  @override
  void add(dynamic data) => _sink.add(data);

  @override
  void addError(Object error, [StackTrace? stackTrace]) =>
      _sink.addError(error, stackTrace);

  @override
  Future addStream(Stream<dynamic> stream) => _sink.addStream(stream);

  @override
  Future get done => _sink.done;

  @override
  Future close([int? closeCode, String? closeReason]) {
    onClose(closeCode, closeReason);
    return _sink.close();
  }
}

class _FakeWebSocketChannel extends StreamChannelMixin<dynamic>
    implements WebSocketChannel {
  final StreamController<dynamic> _incoming = StreamController<dynamic>();
  final StreamController<dynamic> _outgoing = StreamController<dynamic>();
  final Completer<void> _readyCompleter = Completer<void>();

  int? _closeCode;
  String? _closeReason;
  bool closedByClient = false;

  _FakeWebSocketChannel({bool autoReady = true}) {
    if (autoReady) {
      _readyCompleter.complete();
    }
  }

  @override
  String? get protocol => AdminSessionSocket.protocol;

  @override
  int? get closeCode => _closeCode;

  @override
  String? get closeReason => _closeReason;

  @override
  Future<void> get ready => _readyCompleter.future;

  @override
  Stream<dynamic> get stream => _incoming.stream;

  @override
  WebSocketSink get sink => _FakeWebSocketSink(_outgoing.sink, (code, reason) {
        closedByClient = true;
        _closeCode ??= code;
        _closeReason ??= reason;
        if (!_incoming.isClosed) {
          unawaited(_incoming.close());
        }
      });

  void failReady(Object error) {
    if (!_readyCompleter.isCompleted) {
      _readyCompleter.completeError(error);
    }
  }

  void sendJson(Map<String, dynamic> payload) {
    if (!_incoming.isClosed) {
      _incoming.add(jsonEncode(payload));
    }
  }

  Future<void> closeFromServer([int code = 1000, String reason = '']) async {
    _closeCode = code;
    _closeReason = reason;
    if (!_incoming.isClosed) {
      await _incoming.close();
    }
  }
}

Map<String, dynamic> _adminUserJson({String id = 'admin-1'}) => {
      'id': id,
      'name': 'Admin',
      'email': 'admin@example.invalid',
      'phone': '9000000000',
      'role': 'admin',
      'userType': 'admin',
    };

void main() {
  group('AdminSessionSocket', () {
    test('builds ws/wss URI without token in URL and passes subprotocols', () {
      expect(
        AdminSessionSocket.buildWebSocketUri('https://api.example.invalid/')
            .toString(),
        'wss://api.example.invalid/api/auth/admin/session/ws',
      );
      expect(
        AdminSessionSocket.buildWebSocketUri('http://localhost:5000')
            .toString(),
        'ws://localhost:5000/api/auth/admin/session/ws',
      );

      final uris = <Uri>[];
      final protocolsList = <List<String>>[];
      final channels = <_FakeWebSocketChannel>[];

      final socket = AdminSessionSocket(
        channelFactory: (uri, protocols) {
          uris.add(uri);
          protocolsList.add(protocols.toList());
          final ch = _FakeWebSocketChannel();
          channels.add(ch);
          return ch;
        },
      );

      socket.connect(
        baseUrl: 'https://api.example.invalid',
        token: 'secret-jwt-token',
      );
      // Duplicate connect with same session should not open a second channel.
      socket.connect(
        baseUrl: 'https://api.example.invalid',
        token: 'secret-jwt-token',
      );

      expect(uris.length, 1);
      expect(uris.single.hasQuery, isFalse);
      expect(uris.single.toString(), isNot(contains('secret-jwt-token')));
      expect(protocolsList.single, ['kb-admin.v1', 'bearer.secret-jwt-token']);

      socket.dispose();
      expect(channels.single.closedByClient, isTrue);
    });

    test('revoked close code 4401 triggers callback and stops reconnecting',
        () async {
      final channels = <_FakeWebSocketChannel>[];
      var revokedCount = 0;

      final socket = AdminSessionSocket(
        backoffBuilder: (_) => const Duration(milliseconds: 10),
        onSessionRevoked: () => revokedCount++,
        channelFactory: (_, __) {
          final ch = _FakeWebSocketChannel();
          channels.add(ch);
          return ch;
        },
      );

      socket.connect(baseUrl: 'http://localhost:5000', token: 'token-1');
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(socket.status, AdminSocketStatus.connected);

      await channels.single.closeFromServer(4401, 'Session revoked');
      await Future<void>.delayed(const Duration(milliseconds: 30));

      expect(revokedCount, 1);
      expect(socket.status, AdminSocketStatus.disconnected);
      expect(channels.length, 1);
      socket.dispose();
    });

    test(
        'transient 1013 close reconnects with backoff and stops after disconnect',
        () async {
      final channels = <_FakeWebSocketChannel>[];
      final attempts = <int>[];
      var revokedCount = 0;

      final socket = AdminSessionSocket(
        backoffBuilder: (attempt) {
          attempts.add(attempt);
          return const Duration(milliseconds: 15);
        },
        onSessionRevoked: () => revokedCount++,
        channelFactory: (_, __) {
          final ch = _FakeWebSocketChannel();
          channels.add(ch);
          return ch;
        },
      );

      final refreshSignals = <String>[];
      final subscription =
          socket.resourceChangedStream.listen(refreshSignals.add);
      addTearDown(subscription.cancel);
      socket.connect(baseUrl: 'http://localhost:5000', token: 'token-1');
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(socket.status, AdminSocketStatus.connected);

      expect(refreshSignals, isEmpty);
      await channels.first.closeFromServer(1013, 'Session check unavailable');
      expect(socket.status, AdminSocketStatus.reconnecting);
      expect(revokedCount, 0);

      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(attempts, [0]);
      expect(channels.length, 2);
      expect(socket.status, AdminSocketStatus.connected);

      expect(refreshSignals, ['session.reconnected']);

      // Disconnect stops further retries even if old channel closes later.
      socket.disconnect();
      await channels[1].closeFromServer(1013, 'Late close');
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(channels.length, 2);
      expect(socket.status, AdminSocketStatus.disconnected);

      socket.dispose();
    });
  });

  group('AuthBloc session lifecycle', () {
    test('startup preserves remembered token on 503 and recovers on retry',
        () async {
      SharedPreferences.setMockInitialValues({
        AuthBloc.prefRememberMeKey: true,
        AuthBloc.prefTokenKey: 'remembered-token',
      });
      final prefs = await SharedPreferences.getInstance();

      var meStatus = 503;
      final channels = <_FakeWebSocketChannel>[];

      final client = ApiClient(
        baseUrl: 'http://localhost:5000',
        httpClient: MockClient((request) async {
          if (request.url.path == '/api/auth/admin/me') {
            if (meStatus == 503) {
              return http.Response(
                jsonEncode({'success': false, 'message': 'Unavailable'}),
                503,
              );
            }
            return http.Response(
              jsonEncode({'success': true, 'user': _adminUserJson()}),
              200,
            );
          }
          return http.Response('{}', 404);
        }),
      );

      final socket = AdminSessionSocket(
        channelFactory: (_, __) {
          final ch = _FakeWebSocketChannel();
          channels.add(ch);
          return ch;
        },
      );

      final bloc = AuthBloc(
        repository:
            BhandarRepository(apiService: BhandarApiService(apiClient: client)),
        prefs: prefs,
        sessionSocket: socket,
      );

      final firstFailure = await bloc.stream
          .firstWhere((s) => s.status == AuthStatus.unauthenticated);
      expect(firstFailure.isSessionRecoverable, isTrue);
      expect(prefs.getString(AuthBloc.prefTokenKey), 'remembered-token');
      expect(channels, isEmpty);

      // Backend recovers and retry succeeds.
      meStatus = 200;
      bloc.add(const CheckAuthStatus());
      final recovered = await bloc.stream
          .firstWhere((s) => s.status == AuthStatus.authenticated);
      expect(recovered.isAuthenticated, isTrue);
      expect(channels.length, 1);

      await bloc.close();
      expect(channels.single.closedByClient, isTrue);
    });

    test('startup clears remembered token on confirmed 401', () async {
      SharedPreferences.setMockInitialValues({
        AuthBloc.prefRememberMeKey: true,
        AuthBloc.prefTokenKey: 'revoked-token',
      });
      final prefs = await SharedPreferences.getInstance();

      final client = ApiClient(
        baseUrl: 'http://localhost:5000',
        httpClient: MockClient((request) async {
          return http.Response(
            jsonEncode({'success': false, 'message': 'Invalid session'}),
            401,
          );
        }),
      );

      final channels = <_FakeWebSocketChannel>[];
      final socket = AdminSessionSocket(
        channelFactory: (_, __) {
          final ch = _FakeWebSocketChannel();
          channels.add(ch);
          return ch;
        },
      );

      final bloc = AuthBloc(
        repository:
            BhandarRepository(apiService: BhandarApiService(apiClient: client)),
        prefs: prefs,
        sessionSocket: socket,
      );

      final state = await bloc.stream
          .firstWhere((s) => s.status == AuthStatus.unauthenticated);
      expect(state.isSessionRecoverable, isFalse);
      expect(prefs.getString(AuthBloc.prefTokenKey), isNull);
      expect(channels, isEmpty);

      await bloc.close();
    });

    test('session.revoked message logs out AuthBloc and clears saved token',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final client = ApiClient(
        baseUrl: 'http://localhost:5000',
        httpClient: MockClient((request) async {
          if (request.url.path == '/api/auth/login') {
            return http.Response(
              jsonEncode({
                'success': true,
                'token': 'fresh-admin-token',
                'user': _adminUserJson(),
              }),
              200,
            );
          }
          return http.Response('{}', 404);
        }),
      );

      final channels = <_FakeWebSocketChannel>[];
      final socket = AdminSessionSocket(
        channelFactory: (_, __) {
          final ch = _FakeWebSocketChannel();
          channels.add(ch);
          return ch;
        },
      );

      final bloc = AuthBloc(
        repository:
            BhandarRepository(apiService: BhandarApiService(apiClient: client)),
        prefs: prefs,
        sessionSocket: socket,
      );

      await bloc.stream
          .firstWhere((s) => s.status == AuthStatus.unauthenticated);

      bloc.add(const LoginSubmitted(
        identifier: 'admin@example.invalid',
        password: 'TestPassword1!',
        rememberMe: true,
      ));
      await bloc.stream.firstWhere((s) => s.status == AuthStatus.authenticated);
      expect(prefs.getString(AuthBloc.prefTokenKey), 'fresh-admin-token');
      expect(channels.length, 1);

      channels.single.sendJson({'type': 'session.revoked'});
      final expired = await bloc.stream
          .firstWhere((s) => s.status == AuthStatus.unauthenticated);
      expect(expired.errorMessage, contains('expired'));
      expect(prefs.getString(AuthBloc.prefTokenKey), isNull);

      await bloc.close();
    });

    test(
        'transient socket outage keeps admin authenticated and shows reconnecting',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final client = ApiClient(
        baseUrl: 'http://localhost:5000',
        httpClient: MockClient((request) async {
          if (request.url.path == '/api/auth/login') {
            return http.Response(
              jsonEncode({
                'success': true,
                'token': 'fresh-admin-token',
                'user': _adminUserJson(),
              }),
              200,
            );
          }
          if (request.url.path == '/api/auth/admin/logout') {
            return http.Response(jsonEncode({'success': true}), 200);
          }
          return http.Response('{}', 404);
        }),
      );

      final channels = <_FakeWebSocketChannel>[];
      final socket = AdminSessionSocket(
        backoffBuilder: (_) => const Duration(milliseconds: 50),
        channelFactory: (_, __) {
          final ch = _FakeWebSocketChannel();
          channels.add(ch);
          return ch;
        },
      );

      final bloc = AuthBloc(
        repository:
            BhandarRepository(apiService: BhandarApiService(apiClient: client)),
        prefs: prefs,
        sessionSocket: socket,
      );

      await bloc.stream
          .firstWhere((s) => s.status == AuthStatus.unauthenticated);

      bloc.add(const LoginSubmitted(
        identifier: 'admin@example.invalid',
        password: 'TestPassword1!',
        rememberMe: true,
      ));
      await bloc.stream.firstWhere((s) => s.status == AuthStatus.authenticated);

      await channels.single.closeFromServer(1013, 'Session check unavailable');
      final reconnecting = await bloc.stream
          .firstWhere((s) => s.socketStatus == AdminSocketStatus.reconnecting);
      expect(reconnecting.isAuthenticated, isTrue);

      bloc.add(const LogoutRequested());
      await bloc.stream
          .firstWhere((s) => s.status == AuthStatus.unauthenticated);
      expect(prefs.getString(AuthBloc.prefTokenKey), isNull);

      await bloc.close();
    });
  });
}
