import 'dart:convert';

import 'package:bhandar_pannel/core/network/api_client.dart';
import 'package:bhandar_pannel/data/repositories/bhandar_repository.dart';
import 'package:bhandar_pannel/logic/coupons/coupon_bloc.dart';
import 'package:bhandar_pannel/presentation/views/coupons_view.dart';
import 'package:bhandar_pannel/services/bhandar_api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  for (final width in [360.0, 768.0, 1280.0]) {
    testWidgets('coupon editor saves and refreshes at $width logical pixels',
        (tester) async {
      await tester.binding.setSurfaceSize(Size(width, width < 768 ? 700 : 920));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      Map<String, dynamic>? coupon;
      final writes = <String>[];
      final api = BhandarApiService(
          apiClient: ApiClient(
        baseUrl: 'http://localhost:8080',
        httpClient: MockClient((request) async {
          final method = request.method;
          if (method == 'GET') {
            expect(request.url.path, '/api/coupons/admin/list');
            expect(request.url.queryParameters['page'], '1');
            final count = coupon == null ? 0 : 1;
            return http.Response(
                jsonEncode({
                  'data': [if (coupon != null) coupon],
                  'total': count,
                  'pages': count,
                }),
                200);
          }
          writes.add('$method ${request.url.path}');
          if (method == 'DELETE') {
            coupon = null;
            return http.Response('{"success":true}', 200);
          }
          final fields = jsonDecode(request.body) as Map<String, dynamic>;
          expect(
              fields.keys.toSet().difference({
                'code',
                'valueType',
                'value',
                'minimumPurchase',
                'status',
                'startDate',
                'endDate',
              }),
              isEmpty);
          expect(fields['value'], method == 'POST' ? 12.5 : 15.75);
          coupon = {
            '_id': 'coupon-1',
            'startDate': '2026-01-01T00:00:00Z',
            ...fields,
            'effectiveStatus': fields['status'],
            'timesUsed': 0,
          };
          return http.Response(jsonEncode({'success': true, 'data': coupon}),
              method == 'POST' ? 201 : 200);
        }),
      ));
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: BlocProvider(
        create: (_) =>
            CouponBloc(repository: BhandarRepository(apiService: api)),
        child: const CouponsView(),
      ))));
      await tester.pumpAndSettle();
      expect(find.text('No coupons found'), findsOneWidget);
      await tester.ensureVisible(find.text('Create Coupon'));
      await tester.tap(find.text('Create Coupon'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'QATEST');
      await tester.enterText(fields.at(1), '12.5');
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('QATEST'), findsOneWidget);
      await tester.ensureVisible(find.byTooltip('Edit QATEST'));
      await tester.tap(find.byTooltip('Edit QATEST'));
      await tester.pumpAndSettle();
      await tester.enterText(fields.at(1), '15.75');
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('15.75%'), findsOneWidget);
      await tester.ensureVisible(find.byTooltip('Delete QATEST'));
      await tester.tap(find.byTooltip('Delete QATEST'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Delete'));
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('No coupons found'), findsOneWidget);
      expect(writes, [
        'POST /api/coupons',
        'PUT /api/coupons/coupon-1',
        'DELETE /api/coupons/coupon-1'
      ]);
    });
  }
}
