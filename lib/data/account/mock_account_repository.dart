import 'account_repository.dart';

class MockAccountRepository implements AccountRepository {
  MockAccountRepository();

  AccountUser _user = const AccountUser(
    uid: 'demo_user_1',
    displayName: 'Demo User',
    email: null,
    photoUrl: null,
    isDemo: true,
  );

  Set<String> _feedGroups = {'core', 'tackle', 'meta'};

  @override
  bool get isDemoMode => true;

  @override
  AccountUser? get currentUser => _user;

  @override
  Future<AccountSettingsData> loadSettings() async {
    return AccountSettingsData(user: _user, feedGroups: _feedGroups);
  }

  @override
  Future<void> updateDisplayName(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    _user = AccountUser(
      uid: _user.uid,
      displayName: trimmed,
      email: _user.email,
      photoUrl: _user.photoUrl,
      isDemo: true,
    );
  }

  @override
  Future<void> setFeedGroups(Set<String> groups) async {
    final safe = groups.intersection({'core', 'tackle', 'meta'});
    _feedGroups = safe.isEmpty ? {'core'} : safe;
  }

  @override
  Future<void> logout() async {
    // Demo: no-op
  }

  @override
  Future<void> deleteAccountAndData() async {
    // Demo: no-op
  }
}