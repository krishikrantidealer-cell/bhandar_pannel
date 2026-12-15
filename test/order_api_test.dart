import 'dart:convert';

import 'package:bhandar_pannel/core/network/api_client.dart';
import 'package:bhandar_pannel/models/order_model.dart';
import 'package:bhandar_pannel/services/bhandar_api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const orderId = '0123456789abcdef01234567';
  const fixture = {
    '_id': orderId,
    'orderNumber': 'ORD-QA-42',
    'overallStatus': 'CONFIRMED',
    'createdAt': '2026-11-26T00:00:00.000Z',
    'items': [],
  };

  test('loads a server-filtered page and uses its pagination metadata',
      () async {
    final api = BhandarApiService(
        apiClient: ApiClient(
      baseUrl: 'http://localhost:8080',
      httpClient: MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/orders');
        expect(request.url.queryParameters, {
          'paymentStatus': 'captured',
          'fulfillmentStatus': 'DISPATCHED',
          'from': '2026-11-01',
          'page': '2',
          'limit': '20',
          'search': 'ORD-QA',
        });
        return http.Response(
            jsonEncode({
              'data': [fixture],
              'total': 41,
              'pages': 3
            }),
            200);
      }),
    ));
    final page = await api.getOrders(
      page: 2,
      search: ' ORD-QA ',
      filters: const {
        'paymentStatus': 'captured',
        'fulfillmentStatus': 'DISPATCHED',
        'from': '2026-11-01',
      },
    );
    expect(page.total, 41);
    expect(page.pages, 3);
    expect(page.orders.single.id, orderId);
  });

  test('reads detail and uses the dedicated full-order cancellation API', () async {
    final calls = <String>[];
    final api = BhandarApiService(
        apiClient: ApiClient(
      baseUrl: 'http://localhost:8080',
      httpClient: MockClient((request) async {
        calls.add('${request.method} ${request.url.path}');
        if (request.method == 'POST') expect(jsonDecode(request.body), {});
        return http.Response(jsonEncode({
          'data': {...fixture, 'overallStatus': request.method == 'GET' ? 'CONFIRMED' : 'CANCELLED'}
        }), 200);
      }),
    ));
    expect((await api.getOrder(orderId)).orderNumber, fixture['orderNumber']);
    expect((await api.cancelOrder(orderId)).status, OrderStatus.cancelled);
    expect(calls, ['GET /api/orders/$orderId', 'POST /api/orders/$orderId/cancel']);
  });
}
