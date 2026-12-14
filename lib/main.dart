import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:go_router/go_router.dart';
import 'core/config/app_config.dart';
import 'core/network/api_client.dart';
import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'data/repositories/bhandar_repository.dart';
import 'services/bhandar_api_service.dart';
import 'logic/auth/auth_bloc.dart';
import 'logic/auth/auth_event.dart';
import 'logic/theme/theme_bloc.dart';
import 'logic/theme/theme_state.dart';

import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();
  final prefs = await SharedPreferences.getInstance();

  final apiClient = ApiClient(baseUrl: AppConfig.defaultApiBaseUrl);
  final apiService = BhandarApiService(apiClient: apiClient);
  final repository = BhandarRepository(apiService: apiService);

  final authBloc = AuthBloc(repository: repository, prefs: prefs);
  apiClient.onAuthExpired = () => authBloc.add(const AuthSessionExpired());
  final themeBloc = ThemeBloc(prefs: prefs);
  var lastThemeApiUrl = themeBloc.state.apiBaseUrl;
  const configuredApiUrl = String.fromEnvironment('API_BASE_URL');
  apiClient.baseUrl = configuredApiUrl.isNotEmpty
      ? configuredApiUrl
      : (kDebugMode ? AppConfig.localApiBaseUrl : lastThemeApiUrl);
  themeBloc.stream.listen((themeState) {
    if (configuredApiUrl.isEmpty && themeState.apiBaseUrl != lastThemeApiUrl) {
      lastThemeApiUrl = themeState.apiBaseUrl;
      apiClient.baseUrl = themeState.apiBaseUrl;
      apiClient.clearCache();
      authBloc.add(const AuthBaseUrlChanged());
    }
  });
  final router = AppRouter.createRouter(authBloc);

  runApp(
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
}

class BhandarAdminApp extends StatelessWidget {
  final GoRouter router;

  const BhandarAdminApp({super.key, required this.router});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ThemeBloc, ThemeState>(
      builder: (context, themeState) {
        final lightTheme = AppTheme.createTheme(
          palette: themeState.currentPalette,
          isDark: false,
          fontFamily: themeState.fontFamily,
          borderRadius: themeState.borderRadius,
          density: themeState.density,
        );
        final darkTheme = AppTheme.createTheme(
          palette: themeState.currentPalette,
          isDark: true,
          fontFamily: themeState.fontFamily,
          borderRadius: themeState.borderRadius,
          density: themeState.density,
        );

        return MaterialApp.router(
          title: themeState.brandName,
          debugShowCheckedModeBanner: false,
          routerConfig: router,
          themeMode: themeState.themeMode,
          theme: lightTheme,
          darkTheme: darkTheme,
          localizationsDelegates: const [
            quill.FlutterQuillLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          supportedLocales: const [Locale('en')],
          themeAnimationDuration: const Duration(milliseconds: 480),
          themeAnimationCurve: Curves.easeInOutCubic,
        );
      },
    );
  }
}
