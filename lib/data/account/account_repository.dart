import 'package:flutter/widgets.dart';

@immutable
class AccountUser {
  const AccountUser({
    required this.uid,
    required this.displayName,
    this.email,
    this.photoUrl,
    required this.isDemo,
  });

  final String uid;
  final String displayName;
  final String? email;
  final String? photoUrl;
  final bool isDemo;
}

@immutable
class AccountSettingsData {
  const AccountSettingsData({
    required this.user,
    required this.feedGroups,
  });

  final AccountUser user;
  final Set<String> feedGroups;
}

abstract class AccountRepository {
  bool get isDemoMode;

  /// Null when not signed in (Firebase mode). Demo always returns a user.
  AccountUser? get currentUser;

  /// Load settings for the current user (feed groups, display name, etc.)
  Future<AccountSettingsData> loadSettings();

  /// Update display name (also updates publicProfiles and catch authorName in Firebase mode).
  Future<void> updateDisplayName(String name);

  /// Save feed display groups for the user; in Firebase mode also updates public catches visibilityGroups.
  Future<void> setFeedGroups(Set<String> groups);

  /// Sign out (Firebase mode). Demo mode: no-op.
  Future<void> logout();

  /// Delete account + all data/photos (Firebase mode). Demo mode: no-op.
  Future<void> deleteAccountAndData();
}

class AccountRepositoryScope extends InheritedWidget {
  const AccountRepositoryScope({
    super.key,
    required this.repository,
    required super.child,
  });

  final AccountRepository repository;

  static AccountRepository of(BuildContext context) {
    final w =
        context.dependOnInheritedWidgetOfExactType<AccountRepositoryScope>();
    assert(w != null, 'AccountRepositoryScope not found in widget tree');
    return w!.repository;
  }

  @override
  bool updateShouldNotify(AccountRepositoryScope oldWidget) =>
      repository != oldWidget.repository;
}