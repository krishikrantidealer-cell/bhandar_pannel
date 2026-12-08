import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:web_socket_channel/web_socket_channel.dart';

enum AdminSocketStatus {
  disconnected,
  connecting,
  connected,
  reconnecting,
}

typedef AdminSocketChannelFactory = WebSocketChannel Function(
  Uri uri,
  Iterable<String> protocols,
);

typedef AdminSocketBackoffBuilder = Duration Function(int attempt);

class AdminSessionSocket {
  static const String socketPath = '/api/auth/admin/session/ws';
  static const String protocol = 'kb-admin.v1';
  static const String credentialPrefix = 'bearer.';
  static const int closeCodeRevoked = 4401;
  static const int closeCodePolicyViolation = 1008;
  static const int closeCodeTryAgainLater = 1013;

  final AdminSocketChannelFactory _channelFactory;
  final AdminSocketBackoffBuilder _backoffBuilder;
  final StreamController<AdminSocketStatus> _statusController =
      StreamController<AdminSocketStatus>.broadcast();
  final StreamController<String> _resourceChangedController =
      StreamController<String>.broadcast();

  void Function()? onSessionRevoked;

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _reconnectTimer;

  AdminSocketStatus _status = AdminSocketStatus.disconnected;
  String? _activeBaseUrl;
  String? _activeToken;
  int _sessionGeneration = 0;
  int _reconnectAttempt = 0;
  bool _disposed = false;

  AdminSessionSocket({
    AdminSocketChannelFactory? channelFactory,
    AdminSocketBackoffBuilder? backoffBuilder,
    this.onSessionRevoked,
    math.Random? random,
  })  : _channelFactory = channelFactory ??
            ((uri, protocols) =>
                WebSocketChannel.connect(uri, protocols: protocols)),
        _backoffBuilder = backoffBuilder ??
            ((attempt) => defaultBackoffDelay(attempt, random));

  static Duration defaultBackoffDelay(int attempt, [math.Random? random]) {
    final cappedShift = attempt.clamp(0, 4);
    final baseMs = math.min(30000, 2000 * (1 << cappedShift));
    final jitterMs = (random ?? math.Random()).nextInt(1001);
    return Duration(milliseconds: baseMs + jitterMs);
  }

  static Uri buildWebSocketUri(String baseUrl) {
    final parsed = Uri.parse(baseUrl.trim());
    final scheme = parsed.scheme.toLowerCase() == 'https' ? 'wss' : 'ws';
    final normalizedPath = parsed.path.endsWith('/')
        ? parsed.path.substring(0, parsed.path.length - 1)
        : parsed.path;
    return Uri(
      scheme: scheme,
      host: parsed.host,
      port: parsed.hasPort ? parsed.port : null,
      path: '$normalizedPath$socketPath',
    );
  }

  AdminSocketStatus get status => _status;
  Stream<AdminSocketStatus> get statusStream => _statusController.stream;
  Stream<String> get resourceChangedStream => _resourceChangedController.stream;

  void connect({required String baseUrl, required String token}) {
    if (_disposed) return;
    final trimmedUrl = baseUrl.trim();
    if (trimmedUrl.isEmpty || token.isEmpty) return;

    final sameSession = _activeBaseUrl == trimmedUrl && _activeToken == token;
    final isActive = _status == AdminSocketStatus.connected ||
        _status == AdminSocketStatus.connecting ||
        _status == AdminSocketStatus.reconnecting;
    if (sameSession && isActive) {
      return;
    }

    _sessionGeneration++;
    _teardownConnection();
    _activeBaseUrl = trimmedUrl;
    _activeToken = token;
    _reconnectAttempt = 0;
    _openChannel(_sessionGeneration, isRetry: false);
  }

  void retryNow() {
    if (_disposed) return;
    final baseUrl = _activeBaseUrl;
    final token = _activeToken;
    if (baseUrl == null || token == null || token.isEmpty) return;
    if (_status == AdminSocketStatus.connected ||
        _status == AdminSocketStatus.connecting) {
      return;
    }
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _sessionGeneration++;
    _teardownConnection();
    _openChannel(_sessionGeneration, isRetry: true);
  }

  void disconnect() {
    if (_disposed) return;
    _sessionGeneration++;
    _activeBaseUrl = null;
    _activeToken = null;
    _reconnectAttempt = 0;
    _teardownConnection();
    _setStatus(AdminSocketStatus.disconnected);
  }

  void _openChannel(int generation, {required bool isRetry}) {
    if (_disposed || generation != _sessionGeneration) return;
    final baseUrl = _activeBaseUrl;
    final token = _activeToken;
    if (baseUrl == null || token == null || token.isEmpty) return;

    _setStatus(isRetry
        ? AdminSocketStatus.reconnecting
        : AdminSocketStatus.connecting);

    final Uri uri;
    try {
      uri = buildWebSocketUri(baseUrl);
    } catch (_) {
      _handleTransientDisconnect(generation);
      return;
    }

    final WebSocketChannel channel;
    try {
      channel = _channelFactory(uri, [protocol, '$credentialPrefix$token']);
    } catch (_) {
      _handleTransientDisconnect(generation);
      return;
    }

    _channel = channel;
    var closedOrHandled = false;

    _subscription = channel.stream.listen(
      (rawMessage) {
        if (_disposed || generation != _sessionGeneration) return;
        _handleMessage(generation, rawMessage);
      },
      onError: (_) {
        if (_disposed || generation != _sessionGeneration || closedOrHandled) {
          return;
        }
        closedOrHandled = true;
        _handleSocketClosed(generation, channel.closeCode);
      },
      onDone: () {
        if (_disposed || generation != _sessionGeneration || closedOrHandled) {
          return;
        }
        closedOrHandled = true;
        _handleSocketClosed(generation, channel.closeCode);
      },
      cancelOnError: true,
    );

    unawaited(channel.ready.then((_) {
      if (_disposed || generation != _sessionGeneration || closedOrHandled) {
        return;
      }
      _reconnectAttempt = 0;
      _setStatus(AdminSocketStatus.connected);
      if (isRetry && !_resourceChangedController.isClosed) {
        _resourceChangedController.add('session.reconnected');
      }
    }).catchError((_) {
      if (_disposed || generation != _sessionGeneration || closedOrHandled) {
        return;
      }
      closedOrHandled = true;
      _handleSocketClosed(generation, channel.closeCode);
    }));
  }

  void _handleMessage(int generation, dynamic rawMessage) {
    if (_disposed || generation != _sessionGeneration) return;
    try {
      final decoded = jsonDecode(rawMessage.toString());
      if (decoded is! Map) return;
      final type = decoded['type']?.toString();
      if (type == null || type.isEmpty) return;

      if (type == 'session.ready') {
        _reconnectAttempt = 0;
        _setStatus(AdminSocketStatus.connected);
      } else if (type == 'session.revoked') {
        _handleConfirmedRevocation(generation);
      } else if (type.endsWith('.changed')) {
        if (!_resourceChangedController.isClosed) {
          _resourceChangedController.add(type);
        }
      }
    } catch (_) {
      // Ignore malformed payloads on the read-only session channel.
    }
  }

  void _handleSocketClosed(int generation, int? closeCode) {
    if (_disposed || generation != _sessionGeneration) return;
    if (closeCode == closeCodeRevoked ||
        closeCode == closeCodePolicyViolation) {
      _handleConfirmedRevocation(generation);
      return;
    }
    _handleTransientDisconnect(generation);
  }

  void _handleConfirmedRevocation(int generation) {
    if (_disposed || generation != _sessionGeneration) return;
    _sessionGeneration++;
    _activeBaseUrl = null;
    _activeToken = null;
    _reconnectAttempt = 0;
    _teardownConnection();
    _setStatus(AdminSocketStatus.disconnected);
    onSessionRevoked?.call();
  }

  void _handleTransientDisconnect(int generation) {
    if (_disposed || generation != _sessionGeneration) return;
    if (_activeToken == null || _activeToken!.isEmpty) {
      _setStatus(AdminSocketStatus.disconnected);
      return;
    }
    _teardownConnection();
    _setStatus(AdminSocketStatus.reconnecting);
    final delay = _backoffBuilder(_reconnectAttempt);
    _reconnectAttempt++;
    _reconnectTimer = Timer(delay, () {
      if (_disposed || generation != _sessionGeneration) return;
      _openChannel(generation, isRetry: true);
    });
  }

  void _teardownConnection() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    final subscription = _subscription;
    _subscription = null;
    if (subscription != null) {
      unawaited(subscription.cancel());
    }
    final channel = _channel;
    _channel = null;
    if (channel != null) {
      try {
        unawaited(channel.sink.close());
      } catch (_) {}
    }
  }

  void _setStatus(AdminSocketStatus next) {
    if (_disposed || _status == next) return;
    _status = next;
    if (!_statusController.isClosed) {
      _statusController.add(next);
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _sessionGeneration++;
    _activeBaseUrl = null;
    _activeToken = null;
    _teardownConnection();
    unawaited(_statusController.close());
    unawaited(_resourceChangedController.close());
  }
}
