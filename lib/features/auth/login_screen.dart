import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:fishlog_app/l10n_gen/app_localizations.dart';

import 'google_auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _loading = false;
  String? _error;

  final GoogleAuthService _authService = GoogleAuthService();

  Future<void> _signInWithGoogle() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final userCred = await _authService.signInWithGoogle();
      if (userCred == null) {
        // user cancelled
        return;
      }
      // Navigation is handled by authStateChanges() in lib/app/app.dart
    } catch (e) {
      final l10n = AppLocalizations.of(context)!;
      setState(() {
        _error = kDebugMode
            ? '${l10n.googleSignInFailed} ($e)'
            : l10n.googleSignInFailed;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(title: Text('${l10n.appTitle} • ${l10n.loginTitle}')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_error != null) ...[
                Text(_error!, style: const TextStyle(color: Colors.red)),
                const SizedBox(height: 12),
              ],
              FilledButton.icon(
                onPressed: _loading ? null : _signInWithGoogle,
                icon: const Icon(Icons.login),
                label: Text(l10n.continueWithGoogle),
              ),
              const SizedBox(height: 16),
              if (_loading) const CircularProgressIndicator(),
            ],
          ),
        ),
      ),
    );
  }
}
