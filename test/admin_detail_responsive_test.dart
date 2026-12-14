import 'dart:async';
import 'dart:convert';

import 'package:bhandar_pannel/core/network/api_client.dart';
import 'package:bhandar_pannel/data/repositories/bhandar_repository.dart';
import 'package:bhandar_pannel/logic/orders/order_bloc.dart';
import 'package:bhandar_pannel/logic/orders/order_event.dart';
import 'package:bhandar_pannel/logic/orders/order_state.dart';
import 'package:bhandar_pannel/logic/customers/customer_directory_cubit.dart';
import 'package:bhandar_pannel/logic/theme/theme_bloc.dart';
import 'package:bhandar_pannel/presentation/views/customers_view.dart';
import 'package:bhandar_pannel/presentation/views/order_details_view.dart';
import 'package:bhandar_pannel/presentation/views/orders_view.dart';
import 'package:bhandar_pannel/services/bhandar_api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const orderId = '0123456789abcdef01234567';
  const customerId = '1123456789abcdef01234567';
  const order = {
    '_id': orderId,
    'orderNumber': 'KB-RESPONSIVE-1000001',
    'overallStatus': 'CONFIRMED',
    'createdAt': '2026-12-01T06:00:00Z',
    'items': [],
  };
  const warehouseMessage =
      'Configure the Velocity warehouse ID and pickup location before booking';
  const failedShipment = {
    'operationId': 'failed-booking',
    'provider': 'VELOCITY',
    'bookingState': 'FAILED',
    'lastErrorCode': 'VELOCITY_WAREHOUSE_REQUIRED',
    'lastErrorMessage': warehouseMessage,
  };
  test('order refresh keeps rows and a newer search clears stale totals',
      () async {
    final refresh = Completer<http.Response>();
    var requests = 0;
    final api = BhandarApiService(
        apiClient: ApiClient(
      baseUrl: 'http://localhost',
      httpClient: MockClient((request) async {
        requests++;
        if (request.url.queryParameters['search'] == 'different') {
          return http.Response('{"data":[],"total":0,"pages":0}', 200);
        }
        if (requests > 1) return refresh.future;
        return http.Response(
            jsonEncode({
              'data': [order],
              'total': 1,
              'pages': 1,
              'summary': {'totalValue': 120},
            }),
            200);
      }),
    ));
    final bloc = OrderBloc(repository: BhandarRepository(apiService: api));
    addTearDown(bloc.close);
    await bloc.stream
        .firstWhere((state) => state.status == OrderStateStatus.success);
    final refreshing = bloc.stream.firstWhere((state) => state.isRefreshing);
    bloc.add(const LoadOrders(refresh: true));
    final visible = await refreshing;
    expect(visible.isLoading, isFalse);
    expect(visible.orders, hasLength(1));
    expect(visible.summaryTotalValue, 120);

    final search = bloc.stream.firstWhere((state) =>
        state.searchQuery == 'different' &&
        state.status == OrderStateStatus.success);
    bloc.add(const SearchOrders('different'));
    final result = await search;
    expect(result.orders, isEmpty);
    expect(result.summary, isNull);
    refresh.complete(http.Response(
        jsonEncode({
          'data': [order],
          'total': 1,
          'pages': 1
        }),
        200));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.orders, isEmpty);
  });

  test('orders.changed refreshes the selected page and detaches on close',
      () async {
    final signals = StreamController<String>.broadcast();
    addTearDown(signals.close);
    final queries = <Map<String, String>>[];
    final api = BhandarApiService(
        apiClient: ApiClient(
      baseUrl: 'http://localhost',
      httpClient: MockClient((request) async {
        queries.add(request.url.queryParameters);
        return http.Response(
            jsonEncode({
              'data': [order],
              'total': 30,
              'pages': 2,
            }),
            200);
      }),
    ));
    final bloc = OrderBloc(
      repository: BhandarRepository(apiService: api),
      refreshSignals: signals.stream,
    );
    addTearDown(() async {
      if (!bloc.isClosed) await bloc.close();
    });
    await bloc.stream
        .firstWhere((state) => state.status == OrderStateStatus.success);
    final filtered = bloc.stream.firstWhere(
        (state) => state.status == OrderStateStatus.success && state.page == 2);
    bloc.add(const LoadOrders(page: 2, filters: {'paymentStatus': 'created'}));
    await filtered;
    final changed = bloc.stream
        .skipWhile((state) => !state.isRefreshing)
        .firstWhere((state) => !state.isRefreshing);
    signals.add('products.changed');
    signals.add('orders.changed');
    signals.add('orders.changed');
    await changed.timeout(const Duration(seconds: 3));
    expect(queries, hasLength(3));
    expect(queries.last, containsPair('page', '2'));
    expect(queries.last, containsPair('paymentStatus', 'created'));
    await bloc.close();
    expect(signals.hasListener, isFalse);
  });

  test('customers.changed refreshes the active directory query and detaches',
      () async {
    final signals = StreamController<String>.broadcast();
    addTearDown(signals.close);
    final queries = <Map<String, String>>[];
    final api = BhandarApiService(
        apiClient: ApiClient(
      baseUrl: 'http://localhost',
      httpClient: MockClient((request) async {
        queries.add(request.url.queryParameters);
        return http.Response(
            jsonEncode({'data': [], 'total': 20, 'pages': 2}), 200);
      }),
    ));
    final cubit = CustomerDirectoryCubit(
      BhandarRepository(apiService: api),
      refreshSignals: signals.stream,
    );
    addTearDown(() async {
      if (!cubit.isClosed) await cubit.close();
    });

    await cubit.load(2,
        search: 'Anita',
        limit: 10,
        accountStatus: 'ACTIVE',
        isPhoneVerified: true);
    signals.add('products.changed');
    signals.add('customers.changed');
    signals.add('customers.changed');
    await Future<void>.delayed(const Duration(milliseconds: 650));

    expect(queries, hasLength(2));
    expect(queries.last, containsPair('page', '2'));
    expect(queries.last, containsPair('search', 'Anita'));
    expect(queries.last, containsPair('limit', '10'));
    expect(queries.last, containsPair('accountStatus', 'ACTIVE'));
    expect(queries.last, containsPair('isPhoneVerified', 'true'));
    await cubit.close();
    expect(signals.hasListener, isFalse);
  });

  test('customers.changed during a directory request is replayed afterwards',
      () async {
    final firstResponse = Completer<http.Response>();
    final firstStarted = Completer<void>();
    final signals = StreamController<String>.broadcast();
    addTearDown(signals.close);
    var requests = 0;
    final api = BhandarApiService(
        apiClient: ApiClient(
      baseUrl: 'http://localhost',
      httpClient: MockClient((request) async {
        requests++;
        if (requests == 1) {
          firstStarted.complete();
          return firstResponse.future;
        }
        return http.Response(
            jsonEncode({'data': [], 'total': 0, 'pages': 0}), 200);
      }),
    ));
    final cubit = CustomerDirectoryCubit(
      BhandarRepository(apiService: api),
      refreshSignals: signals.stream,
    );
    addTearDown(() async {
      if (!cubit.isClosed) await cubit.close();
    });

    final loaded = cubit.load(1, search: 'Anita');
    await firstStarted.future;
    signals.add('customers.changed');
    await Future<void>.delayed(const Duration(milliseconds: 600));
    expect(requests, 1);
    firstResponse.complete(
        http.Response(jsonEncode({'data': [], 'total': 0, 'pages': 0}), 200));
    await loaded;
    await Future<void>.delayed(const Duration(milliseconds: 650));

    expect(requests, 2);
    expect(cubit.state.status, CustomerDirectoryStatus.success);
    expect(cubit.state.page, 1);
    await cubit.close();
  });

  for (final width in [320.0, 768.0, 1440.0]) {
    for (final view in [
      'Customer details',
      'Customer directory',
      'Order details',
      'Order queue'
    ]) {
      final customer = view.startsWith('Customer');
      testWidgets('$view at $width with enlarged text', (tester) async {
        await tester.binding.setSurfaceSize(Size(width, 760));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final api = BhandarApiService(
            apiClient: ApiClient(
          baseUrl: 'http://localhost',
          httpClient: MockClient((request) async {
            final data = switch (request.url.path) {
              '/api/customers/$customerId' => {
                  'data': {
                    '_id': customerId,
                    'firstName': 'Anita',
                    'lastName': 'Kumar',
                    'email': 'long-customer-address@example.test',
                    'accountStatus': 'ACTIVE',
                    'addresses': [
                      {
                        'addressLine1': 'A long residential delivery address',
                        'city': 'Pune',
                        'state': 'Maharashtra',
                        'isDefault': true
                      }
                    ],
                  }
                },
              '/api/customers/$customerId/orders' => {
                  'data': [order],
                  'total': 1,
                  'pages': 1
                },
              '/api/orders/$orderId' => {'order': order},
              '/api/orders/$orderId/cases' => {'data': <String, dynamic>{}},
              '/api/orders/$orderId/shipments' => {
                  'data': {
                    'operations': [
                      if (width != 768)
                        {
                          'operationId': 'newer-shipment',
                          'provider': 'VELOCITY',
                          'bookingState': width == 320 ? 'CANCELLED' : 'BOOKED',
                          'awbCode': 'test-awb',
                        },
                      failedShipment,
                    ],
                  },
                },
              '/api/customers' => {
                  'data': [
                    {
                      '_id': customerId,
                      'firstName': 'Anita',
                      'lastName': 'Kumar',
                      'email': 'long-customer-address@example.test',
                      'accountStatus': 'ACTIVE',
                    }
                  ],
                  'total': 26,
                  'pages': 2,
                },
              '/api/orders' => {
                  'data': [order],
                  'total': 1,
                  'pages': 1
                },
              _ => throw StateError('Unexpected request ${request.url.path}'),
            };
            return http.Response(jsonEncode(data), 200);
          }),
        ));
        final repository = BhandarRepository(apiService: api);
        await tester.pumpWidget(RepositoryProvider.value(
            value: repository,
            child: MultiBlocProvider(
              providers: [
                BlocProvider(create: (_) => OrderBloc(repository: repository)),
                BlocProvider(create: (_) => ThemeBloc(prefs: prefs)),
              ],
              child: MaterialApp(
                builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(context)
                        .copyWith(textScaler: const TextScaler.linear(1.25)),
                    child: child!),
                home: Scaffold(
                    body: switch (view) {
                  'Customer details' =>
                    const CustomerDetailsView(id: customerId),
                  'Customer directory' => const CustomersView(),
                  'Order queue' => const OrdersView(),
                  _ => const OrderDetailsView(orderId: orderId),
                }),
              ),
            )));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        if (view == 'Order details') {
          final history = find.text('Earlier booking failures');
          final activeWarning =
              find.textContaining('Provider Note (VELOCITY_WAREHOUSE_REQUIRED)');
          if (width == 768) {
            expect(history, findsNothing);
            expect(activeWarning, findsOneWidget);
            expect(find.text('Reconcile'), findsNothing);
          } else {
            expect(activeWarning, findsNothing);
            expect(history, findsOneWidget);
            expect(find.text(warehouseMessage), findsNothing);
            await tester.ensureVisible(history);
            await tester.tap(history);
            await tester.pumpAndSettle();
            expect(find.text(warehouseMessage), findsOneWidget);
            expect(find.text('Reconcile'), findsOneWidget);
            expect(tester.takeException(), isNull);
          }
        }
        if (view == 'Order queue' && width == 320) {
          expect(find.textContaining('Payment:'), findsOneWidget);
          expect(find.text('01 Dec 2026, 11:30 AM IST'), findsOneWidget);
          expect(find.text('Fulfillment: Not created'), findsOneWidget);
        }
        if (view == 'Customer directory' && width == 320) {
          expect(
              find.text('long-customer-address@example.test'), findsOneWidget);
          expect(find.text('Phone unverified'), findsOneWidget);
          expect(
            find.byWidgetPredicate(
              (widget) =>
                  widget is SingleChildScrollView &&
                  widget.scrollDirection == Axis.horizontal,
            ),
            findsNothing,
          );
        }
        expect(
            find.textContaining(
                customer ? 'Anita Kumar' : 'KB-RESPONSIVE-1000001'),
            findsWidgets);
      });
    }
  }
}
