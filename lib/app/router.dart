import 'package:flutter/material.dart';

import 'package:fishlog_app/l10n_gen/app_localizations.dart';

import '../data/catches/catch_repository.dart';
import '../features/catch/add_catch_screen.dart';
import '../features/catch/camera_capture_screen.dart';
import '../features/catch/my_catches_screen.dart';
import '../features/feed/feed_screen.dart';
import '../features/settings/settings_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // ✅ Run upload queue once when app shell starts (Firebase mode),
    // demo mode repo will no-op.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await CatchRepositoryScope.of(context).processUploadQueue();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // ✅ Retry whenever app returns to foreground (Firebase mode),
    // demo mode repo will no-op.
    if (state == AppLifecycleState.resumed && mounted) {
      CatchRepositoryScope.of(context).processUploadQueue();
    }
  }

  Future<void> _openAddCatchFlow(BuildContext context) async {
    final imagePath = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => const CameraCaptureScreen(),
      ),
    );

    if (imagePath == null || imagePath.trim().isEmpty) return;
    if (!mounted) return;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AddCatchScreen(imagePath: imagePath),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    final screens = [
      const FeedScreen(),
      const MyCatchesScreen(),
      const SettingsScreen(),
    ];

    final bool showFab = _index == 1; // ✅ only on "My Catches"

    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: screens,
      ),
      floatingActionButton: showFab
          ? FloatingActionButton(
              tooltip: l10n.addCatchTooltip,
              onPressed: () => _openAddCatchFlow(context),
              child: const Icon(Icons.add),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.rss_feed),
            label: l10n.navFeed,
          ),
          NavigationDestination(
            icon: const Icon(Icons.list_alt),
            label: l10n.navMyCatches,
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings),
            label: l10n.navSettings,
          ),
        ],
      ),
    );
  }
}