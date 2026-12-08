import 'package:bhandar_pannel/core/network/api_client.dart';
import 'package:bhandar_pannel/data/repositories/bhandar_repository.dart';
import 'package:bhandar_pannel/presentation/views/pricing_policy_view.dart';
import 'package:bhandar_pannel/presentation/views/support_policy_view.dart';
import 'package:bhandar_pannel/services/bhandar_api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  for (final width in [320.0, 768.0, 1440.0]) {
    for (final pricing in [true, false]) {
      final action = pricing ? 'Save Policy' : 'Publish Live';
      testWidgets('$action remains reachable at $width with larger text',
          (tester) async {
        await tester.binding.setSurfaceSize(Size(width, 720));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final repository = BhandarRepository(
            apiService: BhandarApiService(
          apiClient: ApiClient(
              baseUrl: 'http://localhost',
              httpClient: MockClient((request) async {
                final body = switch (request.url.path) {
                  '/api/admin/pricing-policy' =>
                    '{"data":{"version":1},"audits":[]}',
                  '/api/admin/storefront' => '{"data":[]}',
                  _ =>
                    throw StateError('Unexpected request: ${request.url.path}'),
                };
                return http.Response(body, 200);
              })),
        ));
        await tester.pumpWidget(RepositoryProvider.value(
            value: repository,
            child: MaterialApp(
              builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: const TextScaler.linear(1.25)),
                  child: child!),
              home: Scaffold(
                  body: pricing
                      ? const PricingPolicyView()
                      : const SupportPolicyView()),
            )));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text(action).hitTestable(), findsOneWidget);
      });
    }
  }
  for (final pricing in [true, false]) {
    testWidgets(
        'policy cannot be saved before a successful load (pricing=$pricing)',
        (tester) async {
      var loads = 0;
      var writes = 0;
      final repository = BhandarRepository(
          apiService: BhandarApiService(
        apiClient: ApiClient(
            baseUrl: 'http://localhost',
            httpClient: MockClient((request) async {
              if (request.method != 'GET') writes++;
              if (++loads == 1) {
                return http.Response('{"message":"Try again"}', 503);
              }
              return http.Response(
                  pricing ? '{"data":{"version":1}}' : '{"data":[]}', 200);
            })),
      ));
      await tester.pumpWidget(RepositoryProvider.value(
          value: repository,
          child: MaterialApp(
            home: Scaffold(
                body: pricing
                    ? const PricingPolicyView()
                    : const SupportPolicyView()),
          )));
      await tester.pumpAndSettle();
      final label = pricing ? 'Save Policy' : 'Publish Live';
      final button = find
          .ancestor(
              of: find.text(label),
              matching: find.byWidgetPredicate((w) => w is FilledButton))
          .first;
      expect(tester.widget<FilledButton>(button).onPressed, isNull);
      expect(writes, 0);
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(loads, 2);
      expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
    });
  }
  testWidgets('pricing conflict blocks a retry until the current version loads',
      (tester) async {
    var reads = 0;
    var writes = 0;
    final repository = BhandarRepository(
        apiService: BhandarApiService(
      apiClient: ApiClient(
          baseUrl: 'http://localhost',
          httpClient: MockClient((request) async {
            if (request.method == 'GET') {
              return http.Response('{"data":{"version":${++reads}}}', 200);
            }
            writes++;
            return http.Response(
                '{"code":"POLICY_VERSION_CONFLICT","message":"Conflict"}', 409);
          })),
    ));
    await tester.pumpWidget(RepositoryProvider.value(
        value: repository,
        child: const MaterialApp(home: Scaffold(body: PricingPolicyView()))));
    await tester.pumpAndSettle();
    final label = find.text('Save Policy');
    final button = find
        .ancestor(
            of: label,
            matching: find.byWidgetPredicate((w) => w is FilledButton))
        .first;
    final advance = find.byWidgetPredicate((widget) =>
        widget is TextField &&
        widget.decoration?.labelText == 'Default Partial % (10-99)');
    await tester.enterText(advance, 'not a number');
    await tester.tap(label);
    await tester.pumpAndSettle();
    expect(writes, 0);
    expect(
        find.textContaining('Partial advance: enter a number'), findsOneWidget);
    await tester.enterText(advance, '12.5');
    await tester.tap(label);
    await tester.pumpAndSettle();
    expect(writes, 1);
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    await tester.tap(find.text('Reload current policy'));
    await tester.pumpAndSettle();
    expect(reads, 2);
    expect(writes, 1);
    expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
  });
}
