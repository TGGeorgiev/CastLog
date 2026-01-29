import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:fishlog_app/l10n_gen/app_localizations.dart';
import 'email_auth_service.dart';

class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  bool _busy = false;

  final EmailAuthService _emailAuth = EmailAuthService();

  Future<void> _resend() async {
  final l10n = AppLocalizations.of(context)!;

  // ✅ Immediate feedback + prevent queue
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(l10n.sendingEmail))); // add l10n key

  if (!mounted) return;
  setState(() => _busy = true);

  try {
    await _emailAuth.resendVerificationEmail();

    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.verificationEmailSent)));
  } on FirebaseAuthException catch (e) {
    if (!mounted) return;

    final msg = switch (e.code) {
      'too-many-requests' => l10n.verificationEmailTooSoon,
      'network-request-failed' => l10n.authOffline,
      _ => l10n.errorGeneric,
    };

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  } catch (_) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.errorGeneric)));
  } finally {
    if (mounted) setState(() => _busy = false);
  }
}

Future<void> _checkAgain() async {
  final l10n = AppLocalizations.of(context)!;

  // ✅ Immediate feedback + prevent queue
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(l10n.checkingVerification))); // add l10n key

  if (!mounted) return;
  setState(() => _busy = true);

  try {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    await user.reload();
    final refreshedUser = FirebaseAuth.instance.currentUser;

    final msg = (refreshedUser != null && refreshedUser.emailVerified)
        ? l10n.emailVerifiedSuccess
        : l10n.emailNotVerified;

    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  } on FirebaseAuthException catch (e) {
    if (!mounted) return;

    final msg = (e.code == 'network-request-failed')
        ? l10n.authOffline
        : l10n.errorGeneric;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  } finally {
    if (mounted) setState(() => _busy = false);
  }
}


  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final user = FirebaseAuth.instance.currentUser;

    return WillPopScope(
      onWillPop: () async => false,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.verifyEmailTitle),
          actions: [
            TextButton(
              onPressed: _busy ? null : _logout,
              child: Text(l10n.logout),
            ),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.mark_email_unread_outlined,
                    size: 56,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.verifyEmailBody(user?.email ?? ''),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 20),

                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _busy ? null : _checkAgain,
                      child: Text(l10n.iVerifiedCheckAgain),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: _busy ? null : _resend,
                      child: Text(l10n.resendVerificationEmail),
                    ),
                  ),

                  if (_busy) ...[
                    const SizedBox(height: 16),
                    const CircularProgressIndicator(),
                  ],

                  const SizedBox(height: 12),
                  Text(
                    l10n.verifyEmailSpamHint,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
