import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fishlog_app/l10n_gen/app_localizations.dart';
import 'package:fishlog_app/app/locale_controller.dart';
import 'package:fishlog_app/app/app.dart';

class _SettingsData {
  const _SettingsData({
    required this.userDoc,
    required this.feedGroups,
  });

  final Map<String, dynamic>? userDoc;
  final Set<String> feedGroups;
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _busy = false;

  Future<_SettingsData>? _settingsFuture;

  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _db => FirebaseFirestore.instance;
  FirebaseStorage get _storage => FirebaseStorage.instance;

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

  void _reloadSettings(User user) {
    if (!mounted) return;
    setState(() {
      _settingsFuture = _loadSettingsData(user);
    });
  }

  bool _isPasswordUser(User user) =>
      user.providerData.any((p) => p.providerId == 'password');

  bool _isGoogleUser(User user) =>
      user.providerData.any((p) => p.providerId == 'google.com');

  DocumentReference<Map<String, dynamic>> _userDocRef(String uid) {
    return _db.collection('users').doc(uid);
  }

  DocumentReference<Map<String, dynamic>> _publicProfileRef(String uid) {
    return _db.collection('publicProfiles').doc(uid);
  }

  Future<Map<String, dynamic>?> _loadUserDoc(String uid) async {
    final snap = await _userDocRef(uid)
        .get(const GetOptions(source: Source.serverAndCache));
    return snap.data();
  }

  Set<String> _feedGroupsFromDoc(Map<String, dynamic>? doc) {
    final raw = doc?['feedDisplayGroups'];

    if (raw is List) {
      final set = raw.whereType<String>().toSet();
      return set.intersection({'core', 'tackle', 'meta'});
    }

    // backward compatibility
    return {'core'};
  }

  Future<_SettingsData> _loadSettingsData(User user) async {
    final doc = await _loadUserDoc(user.uid);
    return _SettingsData(
      userDoc: doc,
      feedGroups: _feedGroupsFromDoc(doc),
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

    final confirmed = await _confirmDialog(
      title: l10n.settingsLogoutTitle,
      message: l10n.settingsLogoutConfirm,
      confirmText: l10n.logout,
      cancelText: l10n.commonCancel,
      destructive: false,
    );
    if (confirmed != true) return;

    _setBusy(true);
    try {
      await _auth.signOut();
      try {
        await GoogleSignIn().signOut();
      } catch (_) {
        // ignore
      }
    } catch (_) {
      _snack(l10n.commonGenericError);
    } finally {
      _setBusy(false);
    }
  }

  Future<void> _editDisplayName(User user) async {
    final l10n = AppLocalizations.of(context);

    final uid = user.uid;
    final userDoc = await _loadUserDoc(uid);
    final current = (userDoc?['displayName'] as String?)?.trim() ?? '';

    final controller = TextEditingController(text: current);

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
      // ✅ 1) Firestore private user doc is our app source-of-truth
      await _userDocRef(uid).set(
        {
          'displayName': name,
          'uid': uid,
          // ✅ privacy: do NOT store email
          'photoURL': user.photoURL,
          'lastLogin': FieldValue.serverTimestamp(),
          'providerIds': user.providerData.map((p) => p.providerId).toList(),
        },
        SetOptions(merge: true),
      );

      // ✅ 1b) PUBLIC minimal profile for Feed
      await _publicProfileRef(uid).set(
        {'displayName': name},
        SetOptions(merge: true),
      );

      // ✅ 2) Sync FirebaseAuth profile too (fixes "relogin reverts name")
      await user.updateDisplayName(name);
      await user.reload();

      // ✅ 3) Keep current Feed behavior immediate: update catches.authorName
      final q =
          await _db.collection('catches').where('uid', isEqualTo: uid).get();
      if (q.docs.isNotEmpty) {
        final batch = _db.batch();
        for (final d in q.docs) {
          batch.update(d.reference, {'authorName': name});
        }
        await batch.commit();
      }

      _snack(l10n.settingsDisplayNameSaved);
      _reloadSettings(user);
    } catch (_) {
      _snack(l10n.commonGenericError);
    } finally {
      _setBusy(false);
    }
  }

  Future<void> _setFeedGroups(User user, Set<String> groups) async {
    final l10n = AppLocalizations.of(context);

    final safe = groups.intersection({'core', 'tackle', 'meta'});

    _setBusy(true);
    try {
      // 1) Save preference on user doc
      await _userDocRef(user.uid).set(
        {'feedDisplayGroups': safe.toList()},
        SetOptions(merge: true),
      );

      // 2) Immediate UX: apply to ALL of user's PUBLIC catches so Feed updates instantly.
      final q = await _db
          .collection('catches')
          .where('uid', isEqualTo: user.uid)
          .where('isPublic', isEqualTo: true)
          .get();

      if (q.docs.isNotEmpty) {
        Future<void> commitChunk(
          List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
        ) async {
          final batch = _db.batch();
          for (final d in docs) {
            batch.update(d.reference, {'visibilityGroups': safe.toList()});
          }
          await batch.commit();
        }

        const chunkSize = 400;
        final docs = q.docs;
        for (var i = 0; i < docs.length; i += chunkSize) {
          final chunk = docs.sublist(
            i,
            (i + chunkSize) > docs.length ? docs.length : (i + chunkSize),
          );
          await commitChunk(chunk);
        }
      }

      _snack(l10n.commonSaved);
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
          content:
              SingleChildScrollView(child: Text(l10n.settingsPrivacyBody)),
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

  Future<String?> _promptPassword() async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController();

    return showDialog<String?>(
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
              onPressed: () => Navigator.pop(ctx, controller.text),
              child: Text(l10n.commonConfirm),
            ),
          ],
        );
      },
    );
  }

  Future<bool> _reauthenticate(User user) async {
    final l10n = AppLocalizations.of(context);

    try {
      if (_isPasswordUser(user)) {
        final pwd = await _promptPassword();
        if (pwd == null) return false;

        final email = user.email;
        if (email == null || email.isEmpty) {
          _snack(l10n.commonGenericError);
          return false;
        }

        final cred = EmailAuthProvider.credential(email: email, password: pwd);
        await user.reauthenticateWithCredential(cred);
        return true;
      }

      if (_isGoogleUser(user)) {
        final g = GoogleSignIn();
        final acct = await g.signIn();
        if (acct == null) return false;

        final auth = await acct.authentication;
        final cred = GoogleAuthProvider.credential(
          idToken: auth.idToken,
          accessToken: auth.accessToken,
        );

        await user.reauthenticateWithCredential(cred);
        return true;
      }

      return true;
    } on FirebaseAuthException catch (e) {
      _snack(l10n.settingsReauthFailed(e.message ?? ''));
      return false;
    } catch (_) {
      _snack(l10n.commonGenericError);
      return false;
    }
  }

  Future<bool> _confirmDeleteByTyping() async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text(l10n.settingsDeleteAccountTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.settingsDeleteAccountBody),
              const SizedBox(height: 12),
              Text(
                l10n.settingsDeleteAccountTypeToConfirm(
                  l10n.settingsDeleteAccountConfirmWord,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: controller,
                decoration: InputDecoration(
                  hintText: l10n.settingsDeleteAccountConfirmWord,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () {
                final typed = controller.text.trim().toUpperCase();
                final requiredWord =
                    l10n.settingsDeleteAccountConfirmWord.trim().toUpperCase();
                Navigator.pop(ctx, typed == requiredWord);
              },
              child: Text(l10n.settingsDeleteAccountAction),
            ),
          ],
        );
      },
    );

    if (ok != true) {
      _snack(l10n.settingsDeleteAccountNotConfirmed);
      return false;
    }
    return true;
  }

  Future<void> _deleteAccountAndData() async {
    final l10n = AppLocalizations.of(context);
    final user = _auth.currentUser;
    if (user == null) return;

    final confirmed = await _confirmDeleteByTyping();
    if (!confirmed) return;

    _setBusy(true);
    try {
      final reauthOk = await _reauthenticate(user);
      if (!reauthOk) {
        _setBusy(false);
        return;
      }

      final catchesSnap =
          await _db.collection('catches').where('uid', isEqualTo: user.uid).get();

      for (final doc in catchesSnap.docs) {
        final data = doc.data();
        final photoPath = data['photoPath'] as String?;
        if (photoPath != null && photoPath.trim().isNotEmpty) {
          try {
            await _storage.ref(photoPath).delete();
          } catch (_) {}
        }
      }

      Future<void> commitBatch(
        List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
      ) async {
        final batch = _db.batch();
        for (final d in docs) {
          batch.delete(d.reference);
        }
        await batch.commit();
      }

      const chunkSize = 400;
      final docs = catchesSnap.docs;
      for (var i = 0; i < docs.length; i += chunkSize) {
        final chunk = docs.sublist(
          i,
          (i + chunkSize) > docs.length ? docs.length : (i + chunkSize),
        );
        await commitBatch(chunk);
      }

      try {
        await _userDocRef(user.uid).delete();
      } catch (_) {}
      try {
        await _publicProfileRef(user.uid).delete();
      } catch (_) {}

      await user.delete();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        _snack(l10n.settingsDeleteRequiresRecentLogin);
      } else {
        _snack(l10n.settingsDeleteFailed(e.message ?? ''));
      }
    } catch (_) {
      _snack(l10n.commonGenericError);
    } finally {
      _setBusy(false);
    }
  }

  Future<void> _changeLanguage() async {
    final l10n = AppLocalizations.of(context);
    final controller = LocaleControllerScope.of(context);

    final currentCode = (controller.locale?.languageCode ??
        Localizations.localeOf(context).languageCode);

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
    _snack(l10n.commonSaved);
  }

  String _languageLabel(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final code = LocaleControllerScope.of(context).locale?.languageCode ??
        Localizations.localeOf(context).languageCode;
    return (code == 'bg')
        ? l10n.settingsLanguageBulgarian
        : l10n.settingsLanguageEnglish;
  }

  String _themeModeLabel(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final brightness = Theme.of(context).brightness;
    
    return brightness == Brightness.dark
        ? l10n.settingsThemeDark
        : l10n.settingsThemeLight;
  }

  Future<String> _getThemeModeLabel(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final prefs = await SharedPreferences.getInstance();
    final mode = prefs.getString('themeMode') ?? 'system';
    
    switch (mode) {
      case 'light':
        return l10n.settingsThemeLight;
      case 'dark':
        return l10n.settingsThemeDark;
      default:
        return l10n.settingsThemeSystem;
    }
  }

  Future<void> _changeTheme() async {
    final l10n = AppLocalizations.of(context);
    final provider = context.findAncestorWidgetOfExactType<AppStateProvider>();
    
    if (provider == null) return;
    
    await showDialog(
      context: context,
      builder: (dialogContext) {
        return SimpleDialog(
          title: Text(l10n.settingsThemeTitle),
          children: [
            ListTile(
              leading: const Icon(Icons.light_mode),
              title: Text(l10n.settingsThemeLight),
              onTap: () async {
                await provider.setThemeMode(ThemeMode.light);
                if (dialogContext.mounted) Navigator.of(dialogContext).pop();
              },
            ),
            ListTile(
              leading: const Icon(Icons.dark_mode),
              title: Text(l10n.settingsThemeDark),
              onTap: () async {
                await provider.setThemeMode(ThemeMode.dark);
                if (dialogContext.mounted) Navigator.of(dialogContext).pop();
              },
            ),
            ListTile(
              leading: const Icon(Icons.brightness_auto),
              title: Text(l10n.settingsThemeSystem),
              onTap: () async {
                await provider.setThemeMode(ThemeMode.system);
                if (dialogContext.mounted) Navigator.of(dialogContext).pop();
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final user = _auth.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.settingsTitle),
      ),
      body: Stack(
        children: [
          if (user == null)
            Center(child: Text(l10n.commonGenericError))
          else
            FutureBuilder<_SettingsData>(
              future: _settingsFuture ??= _loadSettingsData(user),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting &&
                    !snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final data = snap.data;
                final userDoc = data?.userDoc;
                final displayName = (userDoc?['displayName'] as String?)?.trim();
                final groups = data?.feedGroups ?? {'core'};

                bool isChecked(String key) => groups.contains(key);

                Future<void> toggle(String key, bool next) async {
                  final updated = {...groups};
                  if (next) {
                    updated.add(key);
                  } else {
                    updated.remove(key);
                  }
                  await _setFeedGroups(user, updated);
                  if (!mounted) return;
                  _reloadSettings(user);
                }

                final dangerColor = Theme.of(context).colorScheme.error;

                Widget sectionTitle(String text) => Padding(
                      padding: const EdgeInsets.only(top: 16, bottom: 8),
                      child: Text(
                        text,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    );

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Profile header
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 22,
                              backgroundImage: (user.photoURL != null &&
                                      user.photoURL!.isNotEmpty)
                                  ? NetworkImage(user.photoURL!)
                                  : null,
                              child: (user.photoURL == null ||
                                      user.photoURL!.isEmpty)
                                  ? const Icon(Icons.person)
                                  : null,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    (displayName?.isNotEmpty == true)
                                        ? displayName!
                                        : (user.displayName ??
                                            l10n.settingsDefaultUserName),
                                    style:
                                        Theme.of(context).textTheme.titleMedium,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if ((user.email ?? '').trim().isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      user.email!.trim(),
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
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // ACCOUNT
                    sectionTitle(l10n.settingsSectionAccount),
                    Card(
                      child: Column(
                        children: [
                          ListTile(
                            leading: const Icon(Icons.edit),
                            title: Text(l10n.settingsDisplayNameTitle),
                            subtitle: Text(
                              (displayName?.isNotEmpty == true)
                                  ? displayName!
                                  : l10n.settingsDisplayNameNotSet,
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: _busy ? null : () => _editDisplayName(user),
                          ),
                          const Divider(height: 0),
                          ListTile(
                            leading: const Icon(Icons.logout),
                            title: Text(l10n.logout),
                            onTap: _busy ? null : _logout,
                          ),
                        ],
                      ),
                    ),

                    // FEED & PRIVACY (keeps your existing logic/strings)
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

                    // INFO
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
                          FutureBuilder<String>(
                            future: _getThemeModeLabel(context),
                            builder: (context, snapshot) {
                              return ListTile(
                                leading: const Icon(Icons.brightness_6),
                                title: Text(l10n.settingsThemeTitle),
                                subtitle: Text(snapshot.data ?? '...'),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: _busy ? null : _changeTheme,
                              );
                            },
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

                    // DANGER ZONE
                    sectionTitle(l10n.settingsDeleteAccountMenu),
                    Card(
                      child: Column(
                        children: [
                          ListTile(
                            leading:
                                Icon(Icons.delete_forever, color: dangerColor),
                            title: Text(
                              l10n.settingsDeleteAccountMenu,
                              style: TextStyle(color: dangerColor),
                            ),
                            subtitle: Text(l10n.settingsDeleteAccountMenuHint),
                            onTap: _busy ? null : _deleteAccountAndData,
                          ),
                        ],
                      ),
                    ),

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