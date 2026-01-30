import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'package:fishlog_app/l10n_gen/app_localizations.dart';

import '../features/auth/login_screen.dart';
import '../features/auth/verify_email_screen.dart';
import 'router.dart';
import 'locale_controller.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = LocaleControllerScope.of(context);

    return MaterialApp(
      debugShowCheckedModeBanner: false,

      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      locale: controller.locale, // ✅ null = follow device language

      home: StreamBuilder<User?>(
        // ✅ IMPORTANT: reacts to emailVerified changes after user.reload()
        stream: FirebaseAuth.instance.userChanges(),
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
