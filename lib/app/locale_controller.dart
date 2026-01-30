// lib/app/locale_controller.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocaleController extends ChangeNotifier {
  LocaleController(this._locale);

  static const String _prefKey = 'app_locale'; // stores 'bg' or 'en'
  Locale? _locale;

  Locale? get locale => _locale;

  static Future<LocaleController> load() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString(_prefKey);

    if (code == null || code.isEmpty) {
      return LocaleController(null); // follow system by default
    }

    return LocaleController(Locale(code));
  }

  Future<void> setLocale(Locale? locale) async {
    _locale = locale;

    final prefs = await SharedPreferences.getInstance();
    if (locale == null) {
      await prefs.remove(_prefKey);
    } else {
      await prefs.setString(_prefKey, locale.languageCode);
    }

    notifyListeners();
  }
}

/// Lightweight alternative to Provider.
/// Wraps the app and exposes LocaleController via context.
class LocaleControllerScope extends InheritedNotifier<LocaleController> {
  const LocaleControllerScope({
    super.key,
    required LocaleController controller,
    required Widget child,
  }) : super(notifier: controller, child: child);

  static LocaleController of(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<LocaleControllerScope>();
    assert(scope != null, 'LocaleControllerScope not found in widget tree.');
    return scope!.notifier!;
  }
}
