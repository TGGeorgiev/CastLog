import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fishlog_app/l10n_gen/app_localizations.dart';

import '../features/auth/login_screen.dart';
import '../features/auth/verify_email_screen.dart';
import 'router.dart';

class App extends StatefulWidget {
  const App({
    super.key,
    this.locale,
  });

  final Locale? locale;

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  ThemeMode _themeMode = ThemeMode.system;

  @override
  void initState() {
    super.initState();
    _loadThemeMode();
  }

  Future<void> _loadThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    final savedMode = prefs.getString('themeMode') ?? 'system';
    
    setState(() {
      switch (savedMode) {
        case 'light':
          _themeMode = ThemeMode.light;
          break;
        case 'dark':
          _themeMode = ThemeMode.dark;
          break;
        default:
          _themeMode = ThemeMode.system;
      }
    });
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    String modeString;
    switch (mode) {
      case ThemeMode.light:
        modeString = 'light';
        break;
      case ThemeMode.dark:
        modeString = 'dark';
        break;
      case ThemeMode.system:
        modeString = 'system';
        break;
    }
    await prefs.setString('themeMode', modeString);
    setState(() => _themeMode = mode);
  }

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
      locale: widget.locale,
      
      // Theme configuration
      theme: _buildLightTheme(),
      darkTheme: _buildDarkTheme(),
      themeMode: _themeMode,
      
      home: AppStateProvider(
        setThemeMode: setThemeMode,
        child: StreamBuilder<User?>(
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

            return const _ProfileInitializer(child: AppShell());
          },
        ),
      ),
    );
  }

  ThemeData _buildLightTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: Colors.blue,
        brightness: Brightness.light,
      ),
    );
  }

  ThemeData _buildDarkTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: Colors.blue,
        brightness: Brightness.dark,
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
      final snap = await usersRef.get(
        const GetOptions(source: Source.serverAndCache),
      );
      final data = snap.data();

      final firestoreName = (data?['displayName'] ?? '').toString().trim();
      final authName = (authUser.displayName ?? '').toString().trim();

      if (firestoreName.isNotEmpty) {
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

      final l10n = AppLocalizations.of(context);

      final prefix = l10n.defaultDisplayNamePrefix;
      final digits = _stable4DigitsFromUid(uid);
      final generated = '$prefix #$digits';

      await usersRef.set(
        {
          'uid': uid,
          'displayName': generated,
          'photoURL': authUser.photoURL,
          'providerIds': authUser.providerData.map((p) => p.providerId).toList(),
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
      return;
    }
  }

  String _stable4DigitsFromUid(String uid) {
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

/// Provides theme mode setter to descendant widgets
class AppStateProvider extends InheritedWidget {
  const AppStateProvider({
    required this.setThemeMode,
    required super.child,
  });

  final Future<void> Function(ThemeMode) setThemeMode;

  static AppStateProvider? of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<AppStateProvider>();
  }

  @override
  bool updateShouldNotify(AppStateProvider oldWidget) => false;
}