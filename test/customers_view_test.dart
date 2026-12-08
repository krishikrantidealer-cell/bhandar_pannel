import 'dart:convert';

import 'package:bhandar_pannel/core/network/api_client.dart';
import 'package:bhandar_pannel/data/repositories/bhandar_repository.dart';
import 'package:bhandar_pannel/presentation/views/customers_view.dart';
import 'package:bhandar_pannel/services/bhandar_api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('directory searches, pages and opens the saved customer order',
      (tester) async {
    final requests = <Uri>[];
    final client = ApiClient(
        baseUrl: 'http://localhost:8080',
        httpClient: MockClient((request) async {
          requests.add(request.url);
          final response = switch (request.url.path) {
            '/api/customers' => {
                'total': 2,
                'pages': 2,
                'data': [
                  {
                    '_id': 'shopper-1',
                    'firstName': 'Anita',
                    'lastName': 'Kumar'
                  },
                ],
              },
            '/api/customers/shopper-1' => {
                'data': {
                  'firstName': 'Anita',
                  'lastName': 'Kumar',
                  'addresses': [
                    {
                      'addressLine1': 'Test Road',
                      'city': 'Pune',
                      'isDefault': true
                    }
                  ],
                },
              },
            '/api/customers/shopper-1/orders' => {
                'total': 1,
                'pages': 1,
                'data': [
                  {
                    '_id': 'order-1',
                    'orderNumber': 'ORD-QA-42',
                    'overallStatus': 'CONFIRMED'
                  },
                ],
              },
            _ => throw StateError('Unexpected request ${request.url.path}'),
          };
          return http.Response(jsonEncode(response), 200);
        }));
    final repository =
        BhandarRepository(apiService: BhandarApiService(apiClient: client));
    final router = GoRouter(initialLocation: '/customers', routes: [
      GoRoute(
          path: '/customers',
          builder: (_, __) => const Scaffold(body: CustomersView())),
      GoRoute(
          path: '/customers/:id',
          builder: (_, state) => Scaffold(
              body: CustomerDetailsView(id: state.pathParameters['id']!))),
      GoRoute(
          path: '/orders/:id',
          builder: (_, state) =>
              Scaffold(body: Text('Opened ${state.pathParameters['id']}'))),
    ]);
    addTearDown(router.dispose);

    await tester.pumpWidget(RepositoryProvider.value(
      value: repository,
      child: MaterialApp.router(routerConfig: router),
    ));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Anita Kumar');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(
        requests.last.queryParameters, {'page': '1', 'search': 'Anita Kumar'});

    await tester.ensureVisible(find.byTooltip('Next page'));
    await tester.tap(find.byTooltip('Next page'));
    await tester.pumpAndSettle();
    expect(
        requests.last.queryParameters, {'page': '2', 'search': 'Anita Kumar'});
    await tester.ensureVisible(find.text('Anita Kumar').last);
    await tester.tap(find.text('Anita Kumar').last);
    await tester.pumpAndSettle();
    expect(find.text('Test Road, Pune'), findsOneWidget);
    await tester.ensureVisible(find.text('ORD-QA-42'));
    await tester.tap(find.text('ORD-QA-42'));
    await tester.pumpAndSettle();
    expect(find.text('Opened order-1'), findsOneWidget);
  });

  testWidgets(
      'status filter, block, suspend, permanent delete, and confirmation flow',
      (tester) async {
    final requests = <http.Request>[];
    var customerStatus = 'ACTIVE';
    var failNextNoteUpdate = true;

    final client = ApiClient(
        baseUrl: 'http://localhost:8080',
        httpClient: MockClient((request) async {
          requests.add(request);
          if (request.url.path == '/api/customers') {
            return http.Response(
                jsonEncode({
                  'total': 2,
                  'pages': 2,
                  'data': [
                    {
                      '_id': 'shopper-1',
                      'firstName': 'Anita',
                      'lastName': 'Kumar',
                      'accountStatus': customerStatus,
                      'isPhoneVerified': true,
                    },
                  ],
                  'summary': {
                    'totalCustomers': 2,
                    'activeCount': 1,
                    'blockedCount': 0,
                    'suspendedCount': 1,
                    'deletedCount': 0,
                    'verifiedPhoneCount': 1,
                  },
                }),
                200);
          }
          if (request.url.path == '/api/customers/shopper-1' &&
              request.method == 'GET') {
            return http.Response(
                jsonEncode({
                  'data': {
                    '_id': 'shopper-1',
                    'firstName': 'Anita',
                    'lastName': 'Kumar',
                    'phoneNumber': '+919876543210',
                    'accountStatus': customerStatus,
                    'isPhoneVerified': true,
                    'note': 'Initial note',
                    'addresses': [],
                  },
                }),
                200);
          }
          if (request.url.path == '/api/customers/shopper-1/orders') {
            return http.Response(
                jsonEncode({'total': 0, 'pages': 1, 'data': []}), 200);
          }
          if (request.url.path == '/api/customers/shopper-1/status' &&
              request.method == 'PATCH') {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            customerStatus = body['accountStatus'] as String;
            return http.Response(
                jsonEncode({
                  'success': true,
                  'data': {
                    '_id': 'shopper-1',
                    'firstName': 'Anita',
                    'lastName': 'Kumar',
                    'phoneNumber': '+919876543210',
                    'accountStatus': customerStatus,
                    'isPhoneVerified': true,
                    'note': 'Initial note',
                    'addresses': [],
                  },
                }),
                200);
          }
          if (request.url.path == '/api/customers/shopper-1' &&
              request.method == 'DELETE') {
            return http.Response('', 204);
          }
          if (request.url.path == '/api/customers/shopper-1/note' &&
              request.method == 'PATCH') {
            if (failNextNoteUpdate) {
              return http.Response(
                  jsonEncode({'success': false, 'message': 'Note too long'}),
                  400);
            }
          }
          return http.Response('{}', 404);
        }));

    final repository =
        BhandarRepository(apiService: BhandarApiService(apiClient: client));
    final router = GoRouter(initialLocation: '/customers', routes: [
      GoRoute(
          path: '/customers',
          builder: (_, __) => const Scaffold(body: CustomersView())),
      GoRoute(
          path: '/customers/:id',
          builder: (_, state) => Scaffold(
              body: CustomerDetailsView(id: state.pathParameters['id']!))),
    ]);
    addTearDown(router.dispose);

    await tester.pumpWidget(RepositoryProvider.value(
      value: repository,
      child: MaterialApp.router(routerConfig: router),
    ));
    await tester.pumpAndSettle();

    // Page 2 then filter by Suspended -> must reset page to 1
    await tester.ensureVisible(find.byTooltip('Next page'));
    await tester.tap(find.byTooltip('Next page'));
    await tester.pumpAndSettle();
    expect(requests.last.url.queryParameters['page'], '2');

    await tester.ensureVisible(find.text('Suspended accounts'));
    await tester.tap(find.text('Suspended accounts'));
    await tester.pumpAndSettle();
    expect(requests.last.url.queryParameters['page'], '1');
    expect(requests.last.url.queryParameters['accountStatus'], 'SUSPENDED');

    // Open customer detail
    await tester.ensureVisible(find.text('Anita Kumar').last);
    await tester.tap(find.text('Anita Kumar').last);
    await tester.pumpAndSettle();

    // A block is reversible and confirms device logout.
    await tester.ensureVisible(find.text('Status: ACTIVE'));
    await tester.tap(find.text('Status: ACTIVE'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Block temporarily'));
    await tester.pumpAndSettle();
    expect(find.text('Temporarily block this customer?'), findsOneWidget);
    expect(find.textContaining('logged out on all devices'), findsOneWidget);
    await tester.tap(find.text('BLOCKED'));
    await tester.pumpAndSettle();
    expect(find.text('Status: BLOCKED'), findsOneWidget);

    // Suspension is permanent, then enables a separately confirmed hard delete.
    await tester.tap(find.text('Status: BLOCKED'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Suspend permanently'));
    await tester.pumpAndSettle();
    expect(find.text('Permanently suspend this customer?'), findsOneWidget);
    expect(find.textContaining('cannot be reversed'), findsOneWidget);
    await tester.tap(find.text('SUSPENDED'));
    await tester.pumpAndSettle();
    expect(customerStatus, 'SUSPENDED');
    expect(find.text('SUSPENDED'), findsNWidgets(2));
    await tester.ensureVisible(find.text('Delete permanently'));
    await tester.tap(find.text('Delete permanently'));
    await tester.pumpAndSettle();
    expect(find.text('Permanently delete customer?'), findsOneWidget);
    expect(find.textContaining('Linked orders'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'DELETE');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete permanently').last);
    await tester.pumpAndSettle();
    expect(
        requests.any((request) =>
            request.method == 'DELETE' &&
            request.url.path == '/api/customers/shopper-1' &&
            jsonDecode(request.body)['confirmation'] == 'DELETE'),
        isTrue);
  });
}
