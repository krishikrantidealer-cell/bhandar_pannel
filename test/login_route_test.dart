import 'dart:convert';
import 'package:bhandar_pannel/core/network/api_client.dart';
import 'package:bhandar_pannel/core/routing/app_router.dart';
import 'package:bhandar_pannel/data/repositories/bhandar_repository.dart';
import 'package:bhandar_pannel/logic/auth/auth_bloc.dart';
import 'package:bhandar_pannel/logic/auth/auth_event.dart';
import 'package:bhandar_pannel/logic/dashboard/dashboard_bloc.dart';
import 'package:bhandar_pannel/logic/theme/theme_bloc.dart';
import 'package:bhandar_pannel/main.dart';
import 'package:bhandar_pannel/presentation/views/dashboard_view.dart';
import 'package:bhandar_pannel/presentation/views/login_view.dart';
import 'package:bhandar_pannel/services/bhandar_api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final width in [320.0, 768.0, 1440.0]) {
    testWidgets('signed-in navigation and logout at $width logical pixels',
        (tester) async {
      tester.view.physicalSize = Size(width, width < 768 ? 700 : 900);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 1.25;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(() => tester.view.resetPhysicalSize());

      SharedPreferences.setMockInitialValues({
        AuthBloc.prefTokenKey: 'test-token',
        'auth_email': 'admin@test.com',
        'auth_name': 'Admin',
        'auth_role': 'ADMIN',
        AuthBloc.prefRememberMeKey: true,
      });
      final prefs = await SharedPreferences.getInstance();

      final mockClient = MockClient((request) async {
        if (request.url.path.contains('/dashboard')) {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'period': {
                  'key': '7d',
                  'from': '2026-11-24',
                  'to': '2026-11-30'
                },
                'summary': {
                  'totalProducts': 10,
                  'activeCategories': 2,
                  'totalCustomers': 5,
                  'newCustomers': 1,
                  'totalOrders': 1,
                  'totalNetOnlineRevenue': 100,
                  'activeCoupons': 1,
                  'lowStockVariantCount': 0,
                  'outOfStockVariantCount': 0,
                  'attentionOrderCount': 0,
                  'pendingFulfillmentCount': 0,
                  'heldOrderCount': 0,
                  'returnRequestCount': 0,
                  'averageNetOnlineRevenuePerPaidOrder': 100,
                  'allTimeTotalOrders': 1,
                  'allTimeCompletedOrders': 1,
                  'allTimeProcessingOrders': 0,
                  'allTimeTotalRevenue': 100,
                },
                'payments': {
                  'onlineCaptured': 100,
                  'onlineRefunded': 0,
                  'codDue': 0,
                },
                'operations': {
                  'page': 1,
                  'pageSize': 8,
                  'recentCount': 1,
                  'attentionCount': 0,
                  'stockCount': 0,
                },
                'revenueTrend': [],
                'recentOrders': [],
                'attentionOrders': [],
                'lowStockVariants': [],
              }
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.url.path.contains('/auth/me') ||
            request.url.path.contains('/admin/me')) {
          return http.Response(
            jsonEncode({
              'success': true,
              'user': {
                'id': '1',
                'email': 'admin@test.com',
                'name': 'Admin',
                'role': 'ADMIN',
              }
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response(jsonEncode({'success': true, 'data': []}), 200,
            headers: {'content-type': 'application/json'});
      });

      final apiClient =
          ApiClient(baseUrl: 'http://localhost:8080', httpClient: mockClient);
      final apiService = BhandarApiService(apiClient: apiClient);
      final repository = BhandarRepository(apiService: apiService);
      final authBloc = AuthBloc(repository: repository, prefs: prefs);
      final themeBloc = ThemeBloc(prefs: prefs);
      final router = AppRouter.createRouter(authBloc);

      await tester.pumpWidget(
        MultiRepositoryProvider(
          providers: [
            RepositoryProvider<BhandarRepository>.value(value: repository),
          ],
          child: MultiBlocProvider(
            providers: [
              BlocProvider<AuthBloc>.value(value: authBloc),
              BlocProvider<ThemeBloc>.value(value: themeBloc),
            ],
            child: BhandarAdminApp(router: router),
          ),
        ),
      );

      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(find.byType(DashboardView), findsOneWidget);
      final dashboardBloc =
          tester.element(find.byType(DashboardView)).read<DashboardBloc>();
      expect(dashboardBloc.isClosed, isFalse);
      final menu = find.byTooltip('Toggle Navigation');
      if (width < 1100) {
        expect(menu, findsOneWidget);
        await tester.tap(menu);
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 400));
        expect(
            tester
                .state<ScaffoldState>(find.byType(Scaffold).first)
                .isDrawerOpen,
            isTrue);
      } else {
        expect(menu, findsNothing);
      }
      authBloc.add(const LogoutRequested());
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byType(LoginView), findsOneWidget);
      expect(dashboardBloc.isClosed, isTrue);
    });
  }
}
