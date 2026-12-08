import 'dart:async';
import 'dart:convert';

import 'package:bhandar_pannel/core/network/api_client.dart';
import 'package:bhandar_pannel/data/repositories/bhandar_repository.dart';
import 'package:bhandar_pannel/logic/orders/order_detail_cubit.dart';
import 'package:bhandar_pannel/models/order_model.dart';
import 'package:bhandar_pannel/services/bhandar_api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const orderId = '0123456789abcdef01234567';
const path = '/api/orders/$orderId';

http.Response orderResponse(String notes) => http.Response(
    jsonEncode({
      'order': {'_id': orderId, 'orderNumber': 'KB-1', 'notes': notes}
    }),
    200);

OrderDetailCubit makeCubit(Future<http.Response> Function(http.Request) send) {
  final api = BhandarApiService(
      apiClient: ApiClient(
    baseUrl: 'http://localhost',
    httpClient: MockClient(send),
  ));
  return OrderDetailCubit(BhandarRepository(apiService: api), orderId, null);
}

void main() {
  test('a late order fetch cannot replace a successfully updated order',
      () async {
    final started = Completer<void>();
    final pending = Completer<http.Response>();
    final cubit = makeCubit((request) async {
      if (request.url.path == path) {
        started.complete();
        return pending.future;
      }
      return http.Response('{"data":{}}', 200);
    });
    addTearDown(cubit.close);
    final old = cubit.load();
    await started.future;
    await cubit.applyOrder(OrderModel.fromJson({
      '_id': orderId,
      'orderNumber': 'KB-1',
      'notes': 'saved',
    }));
    pending.complete(orderResponse('old'));
    await old;
    expect(cubit.state.order.data?.notes, 'saved');
    expect(cubit.state.verified, isTrue);
  });

  test('shipment failure leaves case data usable and a refresh can recover',
      () async {
    var allowShipments = false;
    final cubit = makeCubit((request) async {
      switch (request.url.path) {
        case path:
          return orderResponse('saved');
        case '$path/cases':
          return http.Response('{"data":{"cases":[{"id":"case-1"}]}}', 200);
        case '$path/shipments':
          return allowShipments
              ? http.Response('{"data":{"operations":[]}}', 200)
              : http.Response('{"message":"Unavailable"}', 503);
        default:
          fail('Unexpected request: ${request.url.path}');
      }
    });
    addTearDown(cubit.close);
    await cubit.load();
    expect(cubit.state.verified, isTrue);
    expect(cubit.state.cases.data['cases'], hasLength(1));
    expect(cubit.state.cases.error, isNull);
    expect(cubit.state.shipments.error, isNotNull);
    expect(cubit.state.shipments.loading, isFalse);
    allowShipments = true;
    await cubit.load();
    expect(cubit.state.shipments.error, isNull);
    expect(cubit.state.shipments.data['operations'], isEmpty);
  });
}
