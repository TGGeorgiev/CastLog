import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'package:fishlog_app/l10n_gen/app_localizations.dart';

import '../features/auth/login_screen.dart';
import '../features/auth/verify_email_screen.dart';
import 'router.dart';

class App extends StatelessWidget {
  const App({
    super.key,
    this.locale,
  });

  final Locale? locale;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,

      // ✅ Localization wiring (generated into lib/l10n_gen/)
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,

      // ✅ Force Bulgarian
      locale: locale ?? const Locale('bg'),

      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          final user = snapshot.data;
          if (user == null) {
            return const LoginScreen();
          }

          // ✅ Require email verification for email/password users
          final hasPasswordProvider =
              user.providerData.any((p) => p.providerId == 'password');

          if (hasPasswordProvider && !user.emailVerified) {
            return const VerifyEmailScreen();
          }

          return const AppShell();
        },
      ),
    );
  }
}
