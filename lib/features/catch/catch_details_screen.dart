import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'package:fishlog_app/l10n_gen/app_localizations.dart';

import 'add_catch_screen.dart';

class CatchDetailsScreen extends StatelessWidget {
  const CatchDetailsScreen({
    super.key,
    required this.catchRef,
  });

  final DocumentReference<Map<String, dynamic>> catchRef;

  Future<bool> _confirmDelete(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.deleteCatchTitle),
        content: Text(l10n.deleteCatchBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  String _fmtTs(BuildContext context, dynamic ts) {
    final l10n = AppLocalizations.of(context)!;

    if (ts is Timestamp) {
      return ts.toDate().toLocal().toString().split('.').first;
    }
    return l10n.unknownValue;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: catchRef.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: Text(l10n.catchDetailsTitle)),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(l10n.errorPrefix(snapshot.error.toString())),
              ),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final doc = snapshot.data;
        final data = doc?.data();

        // If deleted while open
        if (doc == null || !doc.exists || data == null) {
          return Scaffold(
            appBar: AppBar(title: Text(l10n.catchDetailsTitle)),
            body: Center(child: Text(l10n.catchNoLongerExists)),
          );
        }

        final speciesRaw = data['species'];
        final species = (speciesRaw == null || speciesRaw.toString().trim().isEmpty)
            ? l10n.unknownSpecies
            : speciesRaw.toString();

        final water = (data['water'] ?? '').toString().trim();

        final weightKgRaw = data['weightKg'];
        final weightKg = (weightKgRaw is num) ? weightKgRaw.toDouble() : null;

        final lengthCmRaw = data['lengthCm'];
        final lengthCm = (lengthCmRaw is num) ? lengthCmRaw.toDouble() : null;

        final createdAtText = _fmtTs(context, data['createdAt']);
        final updatedAtText =
            data['updatedAt'] != null ? _fmtTs(context, data['updatedAt']) : null;

        return Scaffold(
          appBar: AppBar(
            title: Text(l10n.catchDetailsTitle),
            actions: [
              IconButton(
                tooltip: l10n.edit,
                icon: const Icon(Icons.edit),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => AddCatchScreen(
                        catchRef: catchRef,
                        initialData: data,
                      ),
                    ),
                  );
                },
              ),
              IconButton(
                tooltip: l10n.delete,
                icon: const Icon(Icons.delete),
                onPressed: () async {
                  final ok = await _confirmDelete(context);
                  if (!ok) return;

                  try {
                    await catchRef.delete();
                    if (!context.mounted) return;
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.catchDeleted)),
                    );
                  } catch (e) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.deleteFailed(e.toString()))),
                    );
                  }
                },
              ),
            ],
          ),
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: ListView(
              children: [
                Text(
                  species,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (weightKg != null)
                          Text(
                            '${l10n.weightLabel}: ${weightKg.toStringAsFixed(2)} ${l10n.kgUnit}',
                          ),
                        if (lengthCm != null)
                          Text(
                            '${l10n.lengthLabel}: ${lengthCm.toStringAsFixed(1)} ${l10n.cmUnit}',
                          ),
                        if (water.isNotEmpty)
                          Text(
                            '${l10n.waterLabel}: $water',
                          ),
                        const SizedBox(height: 12),
                        Text('${l10n.createdLabel}: $createdAtText'),
                        if (updatedAtText != null)
                          Text('${l10n.updatedLabel}: $updatedAtText'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => AddCatchScreen(
                          catchRef: catchRef,
                          initialData: data,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.edit),
                  label: Text(l10n.edit),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
