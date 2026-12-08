import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:bhandar_pannel/core/network/api_client.dart';
import 'package:bhandar_pannel/data/repositories/bhandar_repository.dart';
import 'package:bhandar_pannel/logic/auth/auth_bloc.dart';
import 'package:bhandar_pannel/logic/dashboard/dashboard_bloc.dart';
import 'package:bhandar_pannel/logic/dashboard/dashboard_event.dart';
import 'package:bhandar_pannel/logic/dashboard/dashboard_state.dart';
import 'package:bhandar_pannel/presentation/views/dashboard_view.dart';
import 'package:bhandar_pannel/services/bhandar_api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> fixture({int orders = 42}) => {
      'success': true,
      'data': {
        'period': {'key': '7d', 'from': '2026-11-24', 'to': '2026-11-30'},
        'summary': {
          'totalProducts': 128,
          'activeCategories': 12,
          'totalCustomers': 2612,
          'newCustomers': 18,
          'totalOrders': orders,
          'totalNetOnlineRevenue': 180110,
          'activeCoupons': 5,
          'lowStockVariantCount': 7,
          'outOfStockVariantCount': 2,
          'attentionOrderCount': 6,
          'pendingFulfillmentCount': 3,
          'heldOrderCount': 2,
          'returnRequestCount': 1,
          'averageNetOnlineRevenuePerPaidOrder': 4288.33,
          'allTimeTotalOrders': 142,
          'allTimeCompletedOrders': 110,
          'allTimeProcessingOrders': 20,
          'allTimeTotalRevenue': 540250
        },
        'payments': {
          'onlineCaptured': 190110,
          'onlineRefunded': 10000,
          'codDue': 24100
        },
        'operations': {
          'page': 1,
          'pageSize': 8,
          'recentCount': 42,
          'attentionCount': 6,
          'stockCount': 7
        },
        'revenueTrend': List.generate(
            7,
            (i) => {
                  'date': '2026-11-${24 + i}',
                  'amount': 10000 + i * 2500,
                  'orders': i + 1
                }),
        'orderStatuses': [
          {'status': 'CONFIRMED', 'count': 12},
          {'status': 'DELIVERED', 'count': 25},
          {'status': 'HOLD', 'count': 5}
        ],
        'recentOrders': List.generate(
            3,
            (i) => {
                  'orderId': 'order-$i',
                  'orderNumber': 'KB-2026-10$i',
                  'status': 'CONFIRMED',
                  'customerName': 'Test customer $i',
                  'customerPhone': '900000000$i',
                  'totalAmount': 1900 + i * 100,
                  'paymentStatus': 'captured',
                  'paymentType': 'PARTIAL',
                  'fulfillmentStatuses': ['CONFIRMED'],
                  'createdAt': '2026-11-30T05:00:00Z'
                }),
        'attentionOrders': [
          {
            'orderId': 'held-1',
            'orderNumber': 'KB-HOLD-1',
            'status': 'HOLD',
            'customerName': 'Test customer',
            'paymentStatus': 'created',
            'paymentType': 'COD'
          }
        ],
        'lowStockVariants': [
          {
            'productId': 'product-1',
            'title': 'Neem Oil',
            'variantId': 'v1',
            'sku': 'NO-1L',
            'variantLabel': '1 L',
            'stock': 2
          }
        ],
        'topProducts': [
          {
            'productId': 'product-1',
            'title': 'Neem Oil',
            'units': 32,
            'merchandiseValue': 24000
          }
        ],
        'generatedAt': '2026-11-30T05:30:00Z',
      },
    };

void main() {
  setUpAll(() async {
    if (Platform.isWindows) {
      final font = FontLoader('PreviewFont')
        ..addFont(File('C:/Windows/Fonts/arial.ttf')
            .readAsBytes()
            .then((b) => ByteData.sublistView(b)));
      await font.load();
    }
  });
  Future<void> capture(WidgetTester tester, GlobalKey key, String name) async {
    if (Platform.environment['DASHBOARD_CAPTURE'] != 'true') return;
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 1);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File('build/dashboard-preview/$name.png');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  for (final size in [const Size(1440, 1000), const Size(390, 844)]) {
    for (final dark in [false, true]) {
      testWidgets('dashboard renders and filters at ${size.width}, dark=$dark',
          (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final requests = <Uri>[];
        final client = ApiClient(
            baseUrl: 'http://localhost',
            httpClient: MockClient((request) async {
              requests.add(request.url);
              return http.Response(jsonEncode(fixture()), 200);
            }));
        final repository =
            BhandarRepository(apiService: BhandarApiService(apiClient: client));
        final dashboard = DashboardBloc(repository: repository);
        final auth = AuthBloc(repository: repository, prefs: prefs);
        addTearDown(dashboard.close);
        addTearDown(auth.close);
        final key = GlobalKey();
        final router = GoRouter(routes: [
          GoRoute(
              path: '/',
              builder: (_, __) => RepaintBoundary(
                  key: key, child: const Scaffold(body: DashboardView()))),
          GoRoute(
              path: '/orders/:id',
              builder: (_, s) =>
                  Scaffold(body: Text('Opened ${s.pathParameters['id']}')))
        ]);
        addTearDown(router.dispose);
        await tester.pumpWidget(MultiBlocProvider(
            providers: [
              BlocProvider.value(value: dashboard),
              BlocProvider.value(value: auth)
            ],
            child: MaterialApp.router(
                routerConfig: router,
                theme: ThemeData(
                    brightness: dark ? Brightness.dark : Brightness.light,
                    fontFamily: 'PreviewFont',
                    colorSchemeSeed: const Color(0xFF23864D)))));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Net online revenue'), findsNWidgets(2));
        await capture(tester, key,
            '${size.width.toInt()}-${dark ? 'dark' : 'light'}-overview');
        await tester.ensureVisible(find.text('Operations overview'));
        await tester.pumpAndSettle();
        await capture(tester, key,
            '${size.width.toInt()}-${dark ? 'dark' : 'light'}-operations');
        await tester.ensureVisible(find.byType(TextField));
        await tester.enterText(find.byType(TextField), 'KB-2026');
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();
        expect(requests.last.queryParameters['search'], 'KB-2026');
        expect(find.text('View all →'), findsNWidgets(2));
        expect(find.byTooltip('Next page'), findsNothing);
        await tester.ensureVisible(find.text('Low stock'));
        await tester.tap(find.text('Low stock'));
        await tester.pumpAndSettle();
        expect(requests.last.queryParameters.containsKey('page'), isFalse);
        expect(requests.last.queryParameters.containsKey('search'), isFalse);
        await tester.ensureVisible(find.text('Out of stock only'));
        await tester.tap(find.text('Out of stock only'));
        await tester.pumpAndSettle();
        expect(requests.last.queryParameters['stock'], 'out');
        await tester.ensureVisible(find.text('Revenue & order trends'));
        await tester.pumpAndSettle();
        await capture(tester, key,
            '${size.width.toInt()}-${dark ? 'dark' : 'light'}-analytics');
        await tester.ensureVisible(find.text('Order volume'));
        await tester.tap(find.text('Order volume'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Jan'));
        await tester.tap(find.text('Jan'));
        await tester.pumpAndSettle();
        expect(requests.last.queryParameters['period'], 'custom');
        expect(
            requests.last.queryParameters['from']?.endsWith('-01-01'), isTrue);
        final countAfterJan = requests.length;
        final nowIst =
            DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));
        if (nowIst.month < 12) {
          await tester.ensureVisible(find.text('Dec'));
          await tester.tap(find.text('Dec'));
          await tester.pumpAndSettle();
          expect(requests.length, countAfterJan);
        }
        await tester.ensureVisible(find.text('Reset').last);
        await tester.tap(find.text('Reset').last);
        await tester.pumpAndSettle();
        expect(requests.last.queryParameters['period'], '7d');
        await tester.ensureVisible(find.text('Total Orders'));
        expect(find.text('View daily figures (7 days)'), findsNothing);
        expect(find.text('Total Orders'), findsOneWidget);
        expect(find.text('Completed'), findsOneWidget);
        expect(find.text('Processing'), findsOneWidget);
        expect(find.text('Total Revenue'), findsOneWidget);
        await tester.ensureVisible(find.text('Top-selling products'));
        await tester.pumpAndSettle();
        expect(find.text('Payment overview'), findsNothing);
        expect(find.text('View all →'), findsWidgets);
        expect(tester.takeException(), isNull);
      });
    }
  }
  test('refresh bypasses cache; stale responses cannot overwrite newer filters',
      () async {
    final first = Completer<http.Response>();
    var calls = 0;
    final service = BhandarApiService(
        apiClient: ApiClient(
            baseUrl: 'http://localhost',
            httpClient: MockClient((request) async {
              calls++;
              if (calls == 1) return first.future;
              return http.Response(jsonEncode(fixture(orders: 99)), 200);
            })));
    final bloc =
        DashboardBloc(repository: BhandarRepository(apiService: service));
    await Future<void>.delayed(const Duration(milliseconds: 10));
    bloc.add(const LoadDashboardData(filters: {'period': 'today'}));
    await bloc.stream.firstWhere((s) => s.stats.totalOrders == 99);
    first.complete(http.Response(jsonEncode(fixture(orders: 1)), 200));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(bloc.state.stats.totalOrders, 99);
    expect(bloc.state.filters['period'], 'today');
    await service.getDashboardStats();
    await service.getDashboardStats();
    expect(calls, 4);
    bloc.add(const ResetDashboardData());
    await bloc.stream.firstWhere((s) => s.status == DashboardStatus.initial);
    expect(bloc.state.filters, isEmpty);
    await bloc.close();
  });

  testWidgets(
      'dashboard view retries automatically when mounted in failure state',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    var calls = 0;
    final client = ApiClient(
        baseUrl: 'http://localhost',
        httpClient: MockClient((request) async {
          calls++;
          if (calls == 1) {
            return http.Response('{"message":"Unauthorized"}', 401);
          }
          return http.Response(jsonEncode(fixture(orders: 12)), 200);
        }));
    final repository =
        BhandarRepository(apiService: BhandarApiService(apiClient: client));
    final dashboard = DashboardBloc(repository: repository);
    final auth = AuthBloc(repository: repository, prefs: prefs);
    addTearDown(dashboard.close);
    addTearDown(auth.close);
    await dashboard.stream
        .firstWhere((s) => s.status == DashboardStatus.failure);
    final router = GoRouter(routes: [
      GoRoute(
          path: '/', builder: (_, __) => const Scaffold(body: DashboardView())),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(MultiBlocProvider(providers: [
      BlocProvider.value(value: dashboard),
      BlocProvider.value(value: auth)
    ], child: MaterialApp.router(routerConfig: router)));
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(dashboard.state.status, DashboardStatus.success);
    expect(dashboard.state.stats.totalOrders, 12);
  });

  test('dashboard.changed received during a load is refreshed after that load',
      () async {
    final firstResponse = Completer<http.Response>();
    final firstStarted = Completer<void>();
    var calls = 0;
    final signals = StreamController<String>.broadcast();
    final service = BhandarApiService(
        apiClient: ApiClient(
            baseUrl: 'http://localhost',
            httpClient: MockClient((request) async {
              calls++;
              if (calls == 1) {
                firstStarted.complete();
                return firstResponse.future;
              }
              return http.Response(jsonEncode(fixture(orders: 25)), 200);
            })));
    final bloc = DashboardBloc(
      repository: BhandarRepository(apiService: service),
      refreshSignals: signals.stream,
    );
    await firstStarted.future;
    signals.add('dashboard.changed');
    await Future<void>.delayed(const Duration(milliseconds: 600));
    expect(calls, 1);
    firstResponse.complete(http.Response(jsonEncode(fixture(orders: 10)), 200));
    await bloc.stream
        .firstWhere((state) => state.stats.totalOrders == 25)
        .timeout(const Duration(seconds: 3));
    expect(calls, 2);
    await bloc.close();
    await signals.close();
  });
  test(
      'dashboard bloc refreshes on dashboard.changed signal and cleans up on close',
      () async {
    var calls = 0;
    final signals = StreamController<String>.broadcast();
    final service = BhandarApiService(
        apiClient: ApiClient(
            baseUrl: 'http://localhost',
            httpClient: MockClient((request) async {
              calls++;
              return http.Response(
                  jsonEncode(fixture(orders: calls == 1 ? 10 : 25)), 200);
            })));
    final bloc = DashboardBloc(
      repository: BhandarRepository(apiService: service),
      refreshSignals: signals.stream,
    );
    await bloc.stream.firstWhere((s) => s.stats.totalOrders == 10);
    signals.add('dashboard.changed');
    await bloc.stream.firstWhere((s) => s.stats.totalOrders == 25);
    expect(calls, 2);
    await bloc.close();
    expect(signals.hasListener, isFalse);
    await signals.close();
  });
}
