import 'package:bhandar_pannel/logic/auth/auth_bloc.dart';
import 'package:bhandar_pannel/logic/theme/theme_bloc.dart';
import 'package:bhandar_pannel/logic/theme/theme_event.dart';
import 'package:bhandar_pannel/logic/theme/theme_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('resetting theme settings preserves the admin session', () async {
    SharedPreferences.setMockInitialValues({
      AuthBloc.prefTokenKey: 'remembered-admin-token',
      AuthBloc.prefRememberMeKey: true,
      AuthBloc.prefUserKey: '{"id":"admin-1"}',
      'bhandar_theme_mode': 'dark',
      'bhandar_palette_id': 'agriEmerald',
      'unrelated_app_preference': 'preserve-me',
    });
    final prefs = await SharedPreferences.getInstance();
    final bloc = ThemeBloc(prefs: prefs);

    final reset = bloc.stream.firstWhere(
      (state) => state.themeMode == const ThemeState().themeMode,
    );
    bloc.add(const ResetThemeDefaults());
    await reset;
    await bloc.close();

    expect(prefs.getString(AuthBloc.prefTokenKey), 'remembered-admin-token');
    expect(prefs.getBool(AuthBloc.prefRememberMeKey), isTrue);
    expect(prefs.getString(AuthBloc.prefUserKey), '{"id":"admin-1"}');
    expect(prefs.getString('unrelated_app_preference'), 'preserve-me');
    expect(prefs.containsKey('bhandar_theme_mode'), isFalse);
    expect(prefs.containsKey('bhandar_palette_id'), isFalse);
  });
}
