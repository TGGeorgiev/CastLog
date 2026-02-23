import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../data/account/account_repository.dart';
import '../../app/router.dart';
import 'login_screen.dart';
import 'verify_email_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final accountRepo = AccountRepositoryScope.of(context);

    // ✅ Demo mode: never touch auth UI
    if (accountRepo.isDemoMode) {
      return const AppShell();
    }

    // ✅ Firebase mode: react to auth state changes
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.userChanges(),
      builder: (context, snap) {
        final user = snap.data;

        if (snap.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (user == null) {
          return const LoginScreen();
        }

        // If email exists and not verified -> show verify screen
        final hasEmail = (user.email ?? '').trim().isNotEmpty;
        if (hasEmail && !user.emailVerified) {
          return const VerifyEmailScreen();
        }

        return const AppShell();
      },
    );
  }
}