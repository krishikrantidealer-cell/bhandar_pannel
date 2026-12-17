import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/testing.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bhandar_pannel/core/network/api_client.dart';
import 'package:bhandar_pannel/data/models/user_model.dart';
import 'package:bhandar_pannel/data/repositories/bhandar_repository.dart';
import 'package:bhandar_pannel/logic/auth/auth_bloc.dart';
import 'package:bhandar_pannel/logic/auth/auth_state.dart';
import 'package:bhandar_pannel/logic/theme/theme_bloc.dart';
import 'package:bhandar_pannel/presentation/views/login_view.dart';
import 'package:bhandar_pannel/presentation/views/admin_auth_dialogs.dart';
import 'package:bhandar_pannel/services/bhandar_api_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  testWidgets('Admin login keeps its design and removes demo credentials',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final apiClient = ApiClient(
      baseUrl: 'https://api.invalid',
      httpClient: MockClient((_) async => http.Response('{}', 200)),
    );
    final repository =
        BhandarRepository(apiService: BhandarApiService(apiClient: apiClient));
    final authBloc = AuthBloc(repository: repository, prefs: prefs);

    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(MultiRepositoryProvider(
      providers: [
        RepositoryProvider<BhandarRepository>.value(value: repository)
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: authBloc),
          BlocProvider<ThemeBloc>(create: (_) => ThemeBloc(prefs: prefs)),
        ],
        child: const MaterialApp(home: LoginView()),
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Admin Email'), findsOneWidget);
    expect(find.text('Forgot password?'), findsOneWidget);
    expect(find.text('Remember me on this browser'), findsOneWidget);
    expect(find.textContaining('password123'), findsNothing);
    expect(find.text('Email or Mobile Number'), findsNothing);

    await tester.tap(find.text('Forgot password?'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Reset admin password'), findsOneWidget);
    expect(find.text('Admin email'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, 'admin@example.com');
    await tester.tap(find.text('Send instructions'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Reset admin password'), findsNothing);
    expect(
      find.text(
          'If the account is eligible, password reset instructions will be sent.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Change-password fields can be revealed independently',
      (tester) async {
    final repository = BhandarRepository(
      apiService: BhandarApiService(
        apiClient: ApiClient(
          baseUrl: 'https://api.invalid',
          httpClient: MockClient((_) async => http.Response('{}', 200)),
        ),
      ),
    );
    await tester.pumpWidget(MultiRepositoryProvider(
      providers: [
        RepositoryProvider<BhandarRepository>.value(value: repository)
      ],
      child: MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showChangeAdminPasswordDialog(context),
              child: const Text('Open password dialog'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('Open password dialog'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    var fields = tester.widgetList<TextField>(find.byType(TextField)).toList();
    expect(fields, hasLength(3));
    expect(fields.map((field) => field.obscureText), everyElement(isTrue));
    expect(find.byTooltip('Show password'), findsNWidgets(3));

    await tester.tap(find.byTooltip('Show password').at(1));
    await tester.pump();
    fields = tester.widgetList<TextField>(find.byType(TextField)).toList();
    expect(fields.map((field) => field.obscureText), [true, false, true]);
  });

  test('Admin auth service uses all six backend routes and contracts',
      () async {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      if (request.url.path.endsWith('/login')) {
        return http.Response(
            jsonEncode({
              'success': true,
              'message': 'Admin login successful',
              'token': 'server-issued-token',
              'rememberMe': false,
              'user': {
                'id': 'admin-id',
                'name': 'Admin',
                'email': 'admin@example.com',
                'phone': '',
                'role': 'admin',
                'userType': 'admin',
              },
            }),
            200);
      }
      if (request.url.path.endsWith('/me')) {
        return http.Response(
            jsonEncode({
              'success': true,
              'user': {
                'id': 'admin-id',
                'name': 'Admin',
                'email': 'admin@example.com',
                'phone': '',
                'role': 'admin',
                'userType': 'admin',
              },
            }),
            200);
      }
      return http.Response(jsonEncode({'success': true, 'message': 'ok'}), 200);
    });
    final apiClient =
        ApiClient(baseUrl: 'https://api.invalid', httpClient: client);
    final service = BhandarApiService(apiClient: apiClient);

    final user = await service.login(
        identifier: ' Admin@Example.com ',
        password: 'Pass 1',
        rememberMe: false);
    service.setAuthToken(user.token);
    final session = await service.getAdminSession();
    await service.logoutAdmin();
    await service.changeAdminPassword(
        currentPassword: 'Pass 1', password: 'Next1');
    await service.requestAdminPasswordReset(email: ' ADMIN@Example.com ');
    await service.resetAdminPassword(
        email: ' ADMIN@Example.com ', token: 'a' * 43, password: 'Reset1');

    expect(requests.map((request) => request.url.path), [
      '/api/auth/login',
      '/api/auth/admin/me',
      '/api/auth/admin/logout',
      '/api/auth/admin/change-password',
      '/api/auth/admin/forgot-password',
      '/api/auth/admin/reset-password',
    ]);
    expect(jsonDecode(requests[0].body), {
      'email': 'admin@example.com',
      'password': 'Pass 1',
      'rememberMe': false,
    });
    expect(requests[1].headers['authorization'], 'Bearer server-issued-token');
    expect(jsonDecode(requests[3].body), {
      'currentPassword': 'Pass 1',
      'password': 'Next1',
    });
    expect(jsonDecode(requests[4].body), {'email': 'admin@example.com'});
    expect(jsonDecode(requests[5].body), {
      'email': 'admin@example.com',
      'token': 'a' * 43,
      'password': 'Reset1',
    });
    expect(user.token, 'server-issued-token');
    expect(user.isAdmin, isTrue);
    expect(session.id, 'admin-id');
  });

  test('Remembered admin session is revalidated through /admin/me', () async {
    SharedPreferences.setMockInitialValues({
      AuthBloc.prefRememberMeKey: true,
      AuthBloc.prefTokenKey: 'stored-token',
    });
    final prefs = await SharedPreferences.getInstance();
    var requestCount = 0;
    final client = MockClient((request) async {
      requestCount++;
      expect(request.url.path, '/api/auth/admin/me');
      expect(request.headers['authorization'], 'Bearer stored-token');
      return http.Response(
          jsonEncode({
            'success': true,
            'user': {
              'id': 'admin-id',
              'name': 'Admin',
              'email': 'admin@example.com',
              'phone': '',
              'role': 'admin',
              'userType': 'admin',
            },
          }),
          200);
    });
    final repository = BhandarRepository(
      apiService: BhandarApiService(
        apiClient:
            ApiClient(baseUrl: 'https://api.invalid', httpClient: client),
      ),
    );
    final authBloc = AuthBloc(repository: repository, prefs: prefs);
    final state = await authBloc.stream
        .firstWhere((state) => state.isAuthenticated)
        .timeout(const Duration(seconds: 3));

    expect(state.currentUser?.email, 'admin@example.com');
    expect(requestCount, 1);
  });

  test('A rejected access token triggers the global session-expired callback',
      () async {
    var expired = false;
    final client = MockClient((_) async => http.Response(
          jsonEncode({'success': false, 'message': 'Invalid session'}),
          401,
        ));
    final apiClient = ApiClient(
      baseUrl: 'https://api.invalid',
      authToken: 'expired-token',
      onAuthExpired: () => expired = true,
      httpClient: client,
    );

    await expectLater(
        apiClient.get('/api/auth/admin/me'), throwsA(isA<ApiException>()));
    expect(expired, isTrue);
  });

  test('A revoked remembered session is removed during startup validation',
      () async {
    SharedPreferences.setMockInitialValues({
      AuthBloc.prefRememberMeKey: true,
      AuthBloc.prefTokenKey: 'revoked-token',
    });
    final prefs = await SharedPreferences.getInstance();
    final repository = BhandarRepository(
      apiService: BhandarApiService(
        apiClient: ApiClient(
          baseUrl: 'https://api.invalid',
          httpClient: MockClient((_) async => http.Response(
                jsonEncode({'success': false, 'message': 'Invalid session'}),
                401,
              )),
        ),
      ),
    );
    final authBloc = AuthBloc(repository: repository, prefs: prefs);
    final state = await authBloc.stream
        .firstWhere((state) => state.status == AuthStatus.unauthenticated)
        .timeout(const Duration(seconds: 3));

    expect(state.isAuthenticated, isFalse);
    expect(prefs.getString(AuthBloc.prefTokenKey), isNull);
    expect(prefs.getBool(AuthBloc.prefRememberMeKey), isNull);
  });

  test('UserModel does not invent an admin identity from an empty response',
      () {
    final user = UserModel.fromJson({});
    expect(user.isAdmin, isFalse);
    expect(user.id, isEmpty);
    expect(user.email, isNull);
    expect(user.phone, isEmpty);
  });

  test('Admin password validation mirrors the backend policy', () {
    expect(isValidAdminPassword('abc'), isFalse);
    expect(isValidAdminPassword('abcdefgh'), isFalse);
    expect(isValidAdminPassword('12345678'), isFalse);
    expect(isValidAdminPassword('mapletree'), isTrue);
    expect(isValidAdminPassword('ABCD1234'), isTrue);
    expect(isValidAdminPassword('1234'), isFalse);
    expect(isValidAdminPassword('a long passphrase'), isTrue);
    expect(isValidAdminPassword('é' * 37), isFalse);
  });

  test('Admin login rejects a response without a server-issued token',
      () async {
    final service = BhandarApiService(
      apiClient: ApiClient(
        baseUrl: 'https://api.invalid',
        httpClient: MockClient((_) async => http.Response(
            jsonEncode({
              'success': true,
              'user': {
                'id': 'admin-id',
                'name': 'Admin',
                'email': 'admin@example.com',
                'role': 'admin',
                'userType': 'admin',
              },
            }),
            200)),
      ),
    );

    await expectLater(
      service.login(identifier: 'admin@example.com', password: 'Pass1'),
      throwsA(isA<ApiException>()),
    );
  });
}
