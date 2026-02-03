import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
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
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      locale: locale,
      home: StreamBuilder<User?>(
        // ✅ reacts to emailVerified changes after user.reload()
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

          // ✅ User is fully allowed in → ensure profile + sync auth name
          return const _ProfileInitializer(child: AppShell());
        },
      ),
    );
  }
}

class _ProfileInitializer extends StatefulWidget {
  const _ProfileInitializer({required this.child});

  final Widget child;

  @override
  State<_ProfileInitializer> createState() => _ProfileInitializerState();
}

class _ProfileInitializerState extends State<_ProfileInitializer> {
  bool _ran = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_ran) return;
    _ran = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_ensureAndSyncUserProfile());
    });
  }

  Future<void> _ensureAndSyncUserProfile() async {
    final authUser = FirebaseAuth.instance.currentUser;
    if (authUser == null) return;

    final uid = authUser.uid;
    final usersRef = FirebaseFirestore.instance.collection('users').doc(uid);

    try {
      // ✅ More resilient than server-only
      final snap = await usersRef.get(
        const GetOptions(source: Source.serverAndCache),
      );
      final data = snap.data();

      final firestoreName = (data?['displayName'] ?? '').toString().trim();
      final authName = (authUser.displayName ?? '').toString().trim();

      // Case 1: Firestore already has name → sync Auth if needed
      if (firestoreName.isNotEmpty) {
        // Update lastLogin quietly
        await usersRef.set(
          {'lastLogin': FieldValue.serverTimestamp()},
          SetOptions(merge: true),
        );

        if (authName != firestoreName) {
          await authUser.updateDisplayName(firestoreName);
          await authUser.reload();
        }
        return;
      }

      // Case 2: Firestore missing → generate, write to BOTH
      final l10n = AppLocalizations.of(context)!;

      final prefix = l10n.defaultDisplayNamePrefix;
      final digits = _stable4DigitsFromUid(uid);
      final generated = '$prefix #$digits';

      await usersRef.set(
        {
          'uid': uid,
          'displayName': generated,
          'photoURL': authUser.photoURL,
          'providerIds': authUser.providerData.map((p) => p.providerId).toList(),
          // createdAt should exist only once; merge preserves if already there
          'createdAt': FieldValue.serverTimestamp(),
          'lastLogin': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      if (authName != generated) {
        await authUser.updateDisplayName(generated);
        await authUser.reload();
      }
    } catch (_) {
      // Never block app usage; try again next launch.
      return;
    }
  }

  String _stable4DigitsFromUid(String uid) {
    // FNV-1a 32-bit → 0000..9999 (stable)
    const int fnvOffset = 0x811C9DC5;
    const int fnvPrime = 0x01000193;

    int hash = fnvOffset;
    for (final c in uid.codeUnits) {
      hash ^= c;
      hash = (hash * fnvPrime) & 0xFFFFFFFF;
    }

    final n = hash % 10000;
    return n.toString().padLeft(4, '0');
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
