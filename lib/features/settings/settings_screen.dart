import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:fishlog_app/l10n_gen/app_localizations.dart';
import 'package:fishlog_app/app/locale_controller.dart';

import '../../data/account/account_repository.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _busy = false;
  Future<AccountSettingsData>? _future;

  void _setBusy(bool v) {
    if (!mounted) return;
    setState(() => _busy = v);
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _reload() {
    if (!mounted) return;
    setState(() {
      _future = AccountRepositoryScope.of(context).loadSettings();
    });
  }

  Widget _demoBadge(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: cs.surfaceVariant.withOpacity(0.75),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: cs.outlineVariant.withOpacity(0.6)),
      ),
      child: Text(
        'DEMO',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              letterSpacing: 0.8,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }

  Future<bool?> _confirmDialog({
    required String title,
    required String message,
    required String confirmText,
    required String cancelText,
    bool destructive = false,
  }) async {
    return showDialog<bool>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(cancelText),
            ),
            FilledButton(
              style: destructive
                  ? FilledButton.styleFrom(backgroundColor: Colors.red)
                  : null,
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(confirmText),
            ),
          ],
        );
      },
    );
  }

  Future<void> _logout() async {
    final l10n = AppLocalizations.of(context);
    final repo = AccountRepositoryScope.of(context);

    final confirmed = await _confirmDialog(
      title: l10n.settingsLogoutTitle,
      message: l10n.settingsLogoutConfirm,
      confirmText: l10n.logout,
      cancelText: l10n.commonCancel,
    );
    if (confirmed != true) return;

    _setBusy(true);
    try {
      await repo.logout();
    } catch (_) {
      _snack(l10n.commonGenericError);
    } finally {
      _setBusy(false);
      _reload();
    }
  }

  Future<void> _editDisplayName(AccountSettingsData data) async {
    final l10n = AppLocalizations.of(context);
    final repo = AccountRepositoryScope.of(context);

    final controller = TextEditingController(text: data.user.displayName);

    final result = await showDialog<String>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text(l10n.settingsDisplayNameTitle),
          content: TextField(
            controller: controller,
            textInputAction: TextInputAction.done,
            maxLength: 30,
            decoration: InputDecoration(
              hintText: l10n.settingsDisplayNameHint,
              helperText: l10n.settingsDisplayNameHelper,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, controller.text.trim()),
              child: Text(l10n.commonSave),
            ),
          ],
        );
      },
    );

    final name = (result ?? '').trim();
    if (name.isEmpty) return;
    if (name.length < 2) {
      _snack(l10n.settingsDisplayNameTooShort);
      return;
    }
    if (name.length > 30) {
      _snack(l10n.settingsDisplayNameTooLong);
      return;
    }

    _setBusy(true);
    try {
      await repo.updateDisplayName(name);
      _snack(data.user.isDemo ? l10n.commonSaved : l10n.settingsDisplayNameSaved);
      _reload();
    } catch (_) {
      _snack(l10n.commonGenericError);
    } finally {
      _setBusy(false);
    }
  }

  Future<void> _setFeedGroups(Set<String> next) async {
    final l10n = AppLocalizations.of(context);
    final repo = AccountRepositoryScope.of(context);

    _setBusy(true);
    try {
      await repo.setFeedGroups(next);
      _snack(l10n.commonSaved);
      _reload();
    } catch (_) {
      _snack(l10n.commonGenericError);
    } finally {
      _setBusy(false);
    }
  }

  Future<void> _showAbout() async {
    final l10n = AppLocalizations.of(context);

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text(l10n.settingsAboutTitle),
          content: SingleChildScrollView(child: Text(l10n.settingsAboutBody)),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.commonOk),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showPrivacy() async {
    final l10n = AppLocalizations.of(context);

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text(l10n.settingsPrivacyTitle),
          content: SingleChildScrollView(child: Text(l10n.settingsPrivacyBody)),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.commonOk),
            ),
          ],
        );
      },
    );
  }

  Future<void> _changeLanguage() async {
    final l10n = AppLocalizations.of(context);
    final controller = LocaleControllerScope.of(context);

    final currentCode = controller.locale.languageCode;
    String selected = (currentCode == 'bg') ? 'bg' : 'en';

    final result = await showDialog<String?>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setStateDialog) {
            return AlertDialog(
              title: Text(l10n.settingsLanguageTitle),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RadioListTile<String>(
                    value: 'en',
                    groupValue: selected,
                    title: Text(l10n.settingsLanguageEnglish),
                    onChanged: (v) => setStateDialog(() => selected = v!),
                  ),
                  RadioListTile<String>(
                    value: 'bg',
                    groupValue: selected,
                    title: Text(l10n.settingsLanguageBulgarian),
                    onChanged: (v) => setStateDialog(() => selected = v!),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(l10n.commonCancel),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, selected),
                  child: Text(l10n.commonApply),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == null) return;

    await controller.setLocale(Locale(result));
    if (!mounted) return;
    setState(() {});
    _snack(l10n.commonSaved);
  }

  String _languageLabel(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final code = LocaleControllerScope.of(context).locale.languageCode;
    return (code == 'bg')
        ? l10n.settingsLanguageBulgarian
        : l10n.settingsLanguageEnglish;
  }

  String _themeModeLabel(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final mode = LocaleControllerScope.of(context).themeMode;

    switch (mode) {
      case ThemeMode.light:
        return l10n.settingsThemeLight;
      case ThemeMode.dark:
        return l10n.settingsThemeDark;
      case ThemeMode.system:
      default:
        return l10n.settingsThemeSystem;
    }
  }

  Future<void> _changeTheme() async {
    final l10n = AppLocalizations.of(context);
    final controller = LocaleControllerScope.of(context);

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return SimpleDialog(
          title: Text(l10n.settingsThemeTitle),
          children: [
            ListTile(
              leading: const Icon(Icons.light_mode),
              title: Text(l10n.settingsThemeLight),
              onTap: () async {
                await controller.setThemeMode(ThemeMode.light);
                if (mounted) setState(() {});
                if (dialogContext.mounted) Navigator.of(dialogContext).pop();
              },
            ),
            ListTile(
              leading: const Icon(Icons.dark_mode),
              title: Text(l10n.settingsThemeDark),
              onTap: () async {
                await controller.setThemeMode(ThemeMode.dark);
                if (mounted) setState(() {});
                if (dialogContext.mounted) Navigator.of(dialogContext).pop();
              },
            ),
            ListTile(
              leading: const Icon(Icons.brightness_auto),
              title: Text(l10n.settingsThemeSystem),
              onTap: () async {
                await controller.setThemeMode(ThemeMode.system);
                if (mounted) setState(() {});
                if (dialogContext.mounted) Navigator.of(dialogContext).pop();
              },
            ),
          ],
        );
      },
    );

    if (!mounted) return;
    _snack(l10n.commonSaved);
  }

  Future<void> _deleteAccountFlow() async {
    final l10n = AppLocalizations.of(context);
    final repo = AccountRepositoryScope.of(context);

    final confirmed = await _confirmDialog(
      title: l10n.settingsDeleteAccountTitle,
      message: l10n.settingsDeleteAccountBody,
      confirmText: l10n.settingsDeleteAccountAction,
      cancelText: l10n.commonCancel,
      destructive: true,
    );
    if (confirmed != true) return;

    // 🔐 Re-auth (UI layer). Only relevant in Firebase mode.
    if (!repo.isDemoMode) {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        _snack(l10n.commonGenericError);
        return;
      }

      try {
        final isPasswordUser =
            user.providerData.any((p) => p.providerId == 'password');
        if (isPasswordUser) {
          final controller = TextEditingController();

          final password = await showDialog<String?>(
            context: context,
            builder: (ctx) {
              return AlertDialog(
                title: Text(l10n.settingsReauthPasswordTitle),
                content: TextField(
                  controller: controller,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: l10n.settingsReauthPasswordLabel,
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: Text(l10n.commonCancel),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(ctx, controller.text.trim()),
                    child: Text(l10n.commonConfirm),
                  ),
                ],
              );
            },
          );

          if (password == null || password.isEmpty) return;

          final email = (user.email ?? '').trim();
          if (email.isEmpty) {
            _snack(l10n.commonGenericError);
            return;
          }

          final cred = EmailAuthProvider.credential(
            email: email,
            password: password,
          );

          await user.reauthenticateWithCredential(cred);
        }
      } on FirebaseAuthException catch (e) {
        if (e.code == 'requires-recent-login') {
          _snack(l10n.settingsDeleteRequiresRecentLogin);
        } else {
          _snack(l10n.commonGenericError);
        }
        return;
      } catch (_) {
        _snack(l10n.commonGenericError);
        return;
      }
    }

    _setBusy(true);
    try {
      await repo.deleteAccountAndData();
    } catch (_) {
      _snack(l10n.commonGenericError);
    } finally {
      _setBusy(false);
      _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final repo = AccountRepositoryScope.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.settingsTitle),
        actions: [
          if (repo.isDemoMode) _demoBadge(context),
        ],
      ),
      body: Stack(
        children: [
          FutureBuilder<AccountSettingsData>(
            future: _future ??= repo.loadSettings(),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting &&
                  !snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              if (!snap.hasData) {
                return Center(child: Text(l10n.commonGenericError));
              }

              final data = snap.data!;
              final user = data.user;
              final groups = data.feedGroups;

              bool isChecked(String key) => groups.contains(key);

              Future<void> toggle(String key, bool next) async {
                final updated = {...groups};
                if (next) {
                  updated.add(key);
                } else {
                  updated.remove(key);
                }
                await _setFeedGroups(updated);
              }

              Widget sectionTitle(String text) => Padding(
                    padding: const EdgeInsets.only(top: 16, bottom: 8),
                    child: Text(
                      text,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  );

              final dangerColor = Theme.of(context).colorScheme.error;

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundImage: (user.photoUrl != null &&
                                    user.photoUrl!.isNotEmpty)
                                ? NetworkImage(user.photoUrl!)
                                : null,
                            child: (user.photoUrl == null ||
                                    user.photoUrl!.isEmpty)
                                ? const Icon(Icons.person)
                                : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        user.displayName,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if (user.isDemo) _demoBadge(context),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  user.isDemo
                                      ? 'Demo mode (no account)'
                                      : (user.email ?? ''),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                      ),
                                ),
                                if (user.isDemo) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    'To enable Firebase:\nflutter run --dart-define=USE_FIREBASE=true --android-project-arg -PUSE_FIREBASE=true',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurfaceVariant,
                                        ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  sectionTitle(l10n.settingsSectionAccount),
                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.edit),
                          title: Text(l10n.settingsDisplayNameTitle),
                          subtitle: Text(user.displayName),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: _busy ? null : () => _editDisplayName(data),
                        ),
                        if (!user.isDemo) ...[
                          const Divider(height: 0),
                          ListTile(
                            leading: const Icon(Icons.logout),
                            title: Text(l10n.logout),
                            onTap: _busy ? null : _logout,
                          ),
                        ],
                      ],
                    ),
                  ),

                  sectionTitle(l10n.settingsCommunityVisibilityTitle),
                  Card(
                    child: Column(
                      children: [
                        CheckboxListTile(
                          value: isChecked('core'),
                          onChanged:
                              _busy ? null : (v) => toggle('core', v ?? false),
                          title: Text(l10n.settingsFeedGroupCoreTitle),
                          subtitle: Text(l10n.settingsFeedGroupCoreSubtitle),
                        ),
                        const Divider(height: 0),
                        CheckboxListTile(
                          value: isChecked('tackle'),
                          onChanged: _busy
                              ? null
                              : (v) => toggle('tackle', v ?? false),
                          title: Text(l10n.settingsFeedGroupTackleTitle),
                          subtitle: Text(l10n.settingsFeedGroupTackleSubtitle),
                        ),
                        const Divider(height: 0),
                        CheckboxListTile(
                          value: isChecked('meta'),
                          onChanged:
                              _busy ? null : (v) => toggle('meta', v ?? false),
                          title: Text(l10n.settingsFeedGroupMetaTitle),
                          subtitle: Text(l10n.settingsFeedGroupMetaSubtitle),
                        ),
                      ],
                    ),
                  ),

                  sectionTitle(l10n.settingsSectionInfo),
                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.language),
                          title: Text(l10n.settingsLanguageTitle),
                          subtitle: Text(_languageLabel(context)),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: _busy ? null : _changeLanguage,
                        ),
                        const Divider(height: 0),
                        ListTile(
                          leading: const Icon(Icons.brightness_6),
                          title: Text(l10n.settingsThemeTitle),
                          subtitle: Text(_themeModeLabel(context)),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: _busy ? null : _changeTheme,
                        ),
                        const Divider(height: 0),
                        ListTile(
                          leading: const Icon(Icons.info_outline),
                          title: Text(l10n.settingsAboutTitle),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: _busy ? null : _showAbout,
                        ),
                        const Divider(height: 0),
                        ListTile(
                          leading: const Icon(Icons.privacy_tip_outlined),
                          title: Text(l10n.settingsPrivacyTitle),
                          subtitle: Text(l10n.settingsPrivacySubtitle),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: _busy ? null : _showPrivacy,
                        ),
                      ],
                    ),
                  ),

                  if (!user.isDemo) ...[
                    sectionTitle(l10n.settingsDeleteAccountMenu),
                    Card(
                      child: ListTile(
                        leading: Icon(Icons.delete_forever, color: dangerColor),
                        title: Text(
                          l10n.settingsDeleteAccountMenu,
                          style: TextStyle(color: dangerColor),
                        ),
                        subtitle: Text(l10n.settingsDeleteAccountMenuHint),
                        onTap: _busy ? null : _deleteAccountFlow,
                      ),
                    ),
                  ],

                  const SizedBox(height: 12),
                ],
              );
            },
          ),
          if (_busy)
            Positioned.fill(
              child: Container(
                color: Colors.black.withOpacity(0.08),
                child: const Center(child: CircularProgressIndicator()),
              ),
            ),
        ],
      ),
    );
  }
}