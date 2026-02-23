import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'package:fishlog_app/l10n_gen/app_localizations.dart';

import 'locale_controller.dart';
import '../features/auth/auth_gate.dart';

class App extends StatelessWidget {
  const App({
    super.key,
    required this.useFirebase,
    this.locale,
  });

  final bool useFirebase;
  final Locale? locale;

  @override
  Widget build(BuildContext context) {
    final controller = LocaleControllerScope.of(context);

    // Rebuild MaterialApp whenever locale/theme changes.
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,

          // Locale
          locale: locale ?? controller.locale,
          supportedLocales: AppLocalizations.supportedLocales,

          // Theme
          themeMode: controller.themeMode,
          theme: ThemeData.light(),
          darkTheme: ThemeData.dark(),

          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],

          // ✅ Single entry point for both Firebase and Demo
          home: const AuthGate(),
        );
      },
    );
  }
}