import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocaleController extends ChangeNotifier {
  LocaleController({
    required Locale locale,
    required ThemeMode themeMode,
  })  : _locale = locale,
        _themeMode = themeMode;

  static const _prefsKeyLocale = 'app_locale';
  static const _prefsKeyThemeMode = 'app_theme_mode';

  Locale _locale;
  ThemeMode _themeMode;

  Locale get locale => _locale;
  ThemeMode get themeMode => _themeMode;

  static Future<LocaleController> load() async {
    final prefs = await SharedPreferences.getInstance();

    final localeCode = prefs.getString(_prefsKeyLocale);
    final themeModeIndex = prefs.getInt(_prefsKeyThemeMode);

    final locale = (localeCode == null || localeCode.trim().isEmpty)
        ? const Locale('en')
        : Locale(localeCode);

    final themeMode = (themeModeIndex == null ||
            themeModeIndex < 0 ||
            themeModeIndex >= ThemeMode.values.length)
        ? ThemeMode.system
        : ThemeMode.values[themeModeIndex];

    return LocaleController(
      locale: locale,
      themeMode: themeMode,
    );
  }

  Future<void> setLocale(Locale locale) async {
    if (_locale == locale) return;
    _locale = locale;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKeyLocale, locale.languageCode);

    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_prefsKeyThemeMode, mode.index);

    notifyListeners();
  }
}

class LocaleControllerScope extends InheritedWidget {
  const LocaleControllerScope({
    super.key,
    required this.controller,
    required super.child,
  });

  final LocaleController controller;

  static LocaleController of(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<LocaleControllerScope>();
    assert(scope != null, 'LocaleControllerScope not found in widget tree.');
    return scope!.controller;
  }

  @override
  bool updateShouldNotify(LocaleControllerScope oldWidget) {
    // If controller instance changes, rebuild dependents.
    return oldWidget.controller != controller;
  }
}