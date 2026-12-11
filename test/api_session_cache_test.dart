import 'dart:async';
import 'package:bhandar_pannel/core/network/api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  for (final oldStatus in [200, 401]) {
    test('late $oldStatus from the old session cannot affect the new session',
        () async {
      final old = Completer<http.Response>();
      final received = Completer<void>();
      var expired = false;
      var calls = 0;
      final client = ApiClient(
          baseUrl: 'http://first.test',
          authToken: 'old',
          onAuthExpired: () => expired = true,
          httpClient: MockClient((request) async {
            calls++;
            if (request.url.host == 'first.test') {
              received.complete();
              return old.future;
            }
            expect(request.headers['authorization'], 'Bearer new');
            return http.Response('{"result":"new"}', 200);
          }));
      final pending = client.get('/catalog');
      final rejected = expectLater(
          pending,
          throwsA(isA<ApiException>()
              .having((error) => error.code, 'code', 'API_SESSION_CHANGED')));
      await received.future;
      client.authToken = null;
      client.baseUrl = 'http://second.test';
      client.authToken = 'new';
      expect(await client.get('/catalog'), {'result': 'new'});
      old.complete(http.Response('{"result":"old"}', oldStatus));
      await rejected;
      expect(await client.get('/catalog'), {'result': 'new'});
      expect(calls, 2);
      expect(expired, isFalse);
    });
  }

  test('switching authentication clears cached results on the same host',
      () async {
    var calls = 0;
    final client = ApiClient(
        baseUrl: 'http://same.test',
        authToken: 'first',
        httpClient: MockClient(
            (_) async => http.Response('{"result":${++calls}}', 200)));
    expect(await client.get('/catalog'), {'result': 1});
    client.authToken = 'second';
    expect(await client.get('/catalog'), {'result': 2});
  });

  test('PATCH network failures use the shared API exception contract',
      () async {
    final client = ApiClient(
      baseUrl: 'http://same.test',
      httpClient: MockClient((_) async => throw StateError('offline')),
    );

    await expectLater(
      client.patch('/api/orders/order-1/notes', body: {'note': 'check'}),
      throwsA(isA<ApiException>()
          .having((error) => error.message, 'message',
              contains('Network error on PATCH'))
          .having((error) => error.message, 'message', contains('offline'))),
    );
  });
}
