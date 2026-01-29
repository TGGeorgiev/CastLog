import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';

import 'package:fishlog_app/l10n_gen/app_localizations.dart';

import 'google_auth_service.dart';
import 'email_auth_service.dart';
import 'forgot_password_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  bool _loading = false;
  String? _error;

  bool _isRegister = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  final GoogleAuthService _googleAuth = GoogleAuthService();
  final EmailAuthService _emailAuth = EmailAuthService();

  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) return;
      setState(() => _error = null);
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  void _clearEmailForm() {
    _emailCtrl.clear();
    _passwordCtrl.clear();
    _confirmCtrl.clear();
  }

  String _mapAuthError(AppLocalizations l10n, String code) {
    switch (code) {
      case 'network-request-failed':
        return l10n.authOffline;

      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
      case 'invalid-login-credentials':
        return l10n.invalidEmailOrPassword;

      case 'email-already-in-use':
        return l10n.emailAlreadyInUse;

      case 'weak-password':
        return l10n.weakPassword;

      case 'invalid-email':
        return l10n.enterValidEmail;

      default:
        return l10n.errorGeneric;
    }
  }

  bool _looksLikeOfflinePlatformError(PlatformException e) {
    final code = e.code.toLowerCase();
    final msg = (e.message ?? '').toLowerCase();
    return code.contains('network') ||
        msg.contains('network') ||
        msg.contains('offline') ||
        msg.contains('no internet') ||
        msg.contains('connection');
  }

  Future<void> _signInWithGoogle() async {
    final l10n = AppLocalizations.of(context)!;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final userCred = await _googleAuth.signInWithGoogle();
      if (userCred == null) return;
      // Auth gate will navigate.
    } on FirebaseAuthException catch (e) {
      setState(() => _error = _mapAuthError(l10n, e.code));
    } on PlatformException catch (e) {
      setState(() => _error = _looksLikeOfflinePlatformError(e)
          ? l10n.authOffline
          : l10n.googleSignInFailed);
    } catch (e) {
      setState(() => _error = kDebugMode ? e.toString() : l10n.googleSignInFailed);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submitEmail() async {
    final l10n = AppLocalizations.of(context)!;

    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;

    if (email.isEmpty || password.isEmpty) {
      setState(() => _error = l10n.requiredField);
      return;
    }

    if (_isRegister) {
      final confirm = _confirmCtrl.text;
      if (confirm.isEmpty) {
        setState(() => _error = l10n.requiredField);
        return;
      }
      if (password != confirm) {
        setState(() => _error = l10n.passwordsDoNotMatch);
        return;
      }
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      if (_isRegister) {
        await _emailAuth.register(email: email, password: password);

        if (!mounted) return;

        _clearEmailForm();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.verificationEmailSent)),
        );

        setState(() {
          _isRegister = false;
          _obscurePassword = true;
          _obscureConfirm = true;
        });

        // App will show VerifyEmailScreen automatically (user is signed in).
        return;
      }

      // Login
      final cred = await _emailAuth.signIn(email: email, password: password);
      final user = cred.user;
      if (user == null) return;

      await user.reload();
      final refreshed = FirebaseAuth.instance.currentUser;

      if (refreshed != null && !refreshed.emailVerified) {
        // ✅ IMPORTANT CHANGE:
        // Do NOT sign out and do NOT show login error.
        // Let the App gate route to VerifyEmailScreen consistently.
        return;
      }

      // Auth gate will navigate.
    } on FirebaseAuthException catch (e) {
      setState(() => _error = _mapAuthError(l10n, e.code));
    } catch (e) {
      setState(() => _error = kDebugMode ? e.toString() : l10n.errorGeneric);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _errorBox(String msg) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.red.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.red.withOpacity(0.25)),
        ),
        child: Text(msg, style: const TextStyle(color: Colors.red)),
      ),
    );
  }

  Widget _cardWrap({required Widget child}) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(top: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text('${l10n.appTitle} • ${l10n.loginTitle}'),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(icon: const Icon(Icons.g_mobiledata), text: l10n.googleTab),
            Tab(icon: const Icon(Icons.mail_outline), text: l10n.emailTab),
          ],
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            children: [
              if (_error != null) _errorBox(_error!),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    // GOOGLE TAB
                    SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: _cardWrap(
                        child: Column(
                          children: [
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: _loading ? null : _signInWithGoogle,
                                icon: const Icon(Icons.login),
                                label: Text(l10n.continueWithGoogle),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(l10n.googleLoginHint, textAlign: TextAlign.center),
                            if (_loading) ...[
                              const SizedBox(height: 16),
                              const CircularProgressIndicator(),
                            ],
                          ],
                        ),
                      ),
                    ),

                    // EMAIL TAB
                    SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: _cardWrap(
                        child: Column(
                          children: [
                            TextField(
                              controller: _emailCtrl,
                              enabled: !_loading,
                              keyboardType: TextInputType.emailAddress,
                              decoration: InputDecoration(labelText: l10n.email),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _passwordCtrl,
                              enabled: !_loading,
                              obscureText: _obscurePassword,
                              decoration: InputDecoration(
                                labelText: l10n.password,
                                suffixIcon: IconButton(
                                  tooltip: l10n.showHidePassword,
                                  onPressed: _loading
                                      ? null
                                      : () => setState(() {
                                            _obscurePassword = !_obscurePassword;
                                          }),
                                  icon: Icon(
                                    _obscurePassword ? Icons.visibility : Icons.visibility_off,
                                  ),
                                ),
                              ),
                            ),

                            if (_isRegister) ...[
                              const SizedBox(height: 8),
                              TextField(
                                controller: _confirmCtrl,
                                enabled: !_loading,
                                obscureText: _obscureConfirm,
                                decoration: InputDecoration(
                                  labelText: l10n.confirmPassword,
                                  suffixIcon: IconButton(
                                    tooltip: l10n.showHidePassword,
                                    onPressed: _loading
                                        ? null
                                        : () => setState(() {
                                              _obscureConfirm = !_obscureConfirm;
                                            }),
                                    icon: Icon(
                                      _obscureConfirm ? Icons.visibility : Icons.visibility_off,
                                    ),
                                  ),
                                ),
                              ),
                            ],

                            const SizedBox(height: 16),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton(
                                onPressed: _loading ? null : _submitEmail,
                                child: Text(_isRegister ? l10n.register : l10n.login),
                              ),
                            ),

                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: _loading
                                  ? null
                                  : () {
                                      setState(() {
                                        _isRegister = !_isRegister;
                                        _error = null;
                                        _obscurePassword = true;
                                        _obscureConfirm = true;
                                      });
                                      _clearEmailForm();
                                    },
                              child: Text(
                                _isRegister ? l10n.alreadyHaveAccount : l10n.createAccount,
                              ),
                            ),

                            if (!_isRegister)
                              TextButton(
                                onPressed: _loading
                                    ? null
                                    : () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) => const ForgotPasswordScreen(),
                                          ),
                                        );
                                      },
                                child: Text(l10n.forgotPassword),
                              ),

                            if (_loading) ...[
                              const SizedBox(height: 16),
                              const CircularProgressIndicator(),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
