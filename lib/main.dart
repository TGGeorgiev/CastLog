import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';

import 'app/app.dart';
import 'app/locale_controller.dart';

import 'data/catches/catch_repository.dart';
import 'data/catches/firebase_catch_repository.dart';
import 'data/catches/mock_catch_repository.dart';

import 'data/account/account_repository.dart';
import 'data/account/firebase_account_repository.dart';
import 'data/account/mock_account_repository.dart';

/// Demo Mode (default):
/// Firebase is DISABLED unless explicitly enabled at build/run time.
///
/// Enable Firebase locally (requires android/app/google-services.json):
/// flutter run --dart-define=USE_FIREBASE=true --android-project-arg -PUSE_FIREBASE=true
const bool kUseFirebaseRequested =
    bool.fromEnvironment('USE_FIREBASE', defaultValue: false);

Future<bool> _tryInitFirebase() async {
  if (!kUseFirebaseRequested) {
    debugPrint('Running in DEMO mode (Firebase disabled)');
    return false;
  }

  try {
    await Firebase.initializeApp();
    debugPrint('Firebase initialized successfully');
    return true;
  } catch (e) {
    debugPrint('Firebase initialization failed, falling back to DEMO mode: $e');
    return false;
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final bool useFirebase = await _tryInitFirebase();

  final localeController = await LocaleController.load();

  final CatchRepository catchRepo =
      useFirebase ? FirebaseCatchRepository() : MockCatchRepository();

  final AccountRepository accountRepo =
      useFirebase ? FirebaseAccountRepository() : MockAccountRepository();

  runApp(
    LocaleControllerScope(
      controller: localeController,
      child: CatchRepositoryScope(
        repository: catchRepo,
        child: AccountRepositoryScope(
          repository: accountRepo,
          child: App(useFirebase: useFirebase),
        ),
      ),
    ),
  );
}