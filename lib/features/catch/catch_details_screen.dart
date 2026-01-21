import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'add_catch_screen.dart';

class CatchDetailsScreen extends StatelessWidget {
  const CatchDetailsScreen({
    super.key,
    required this.catchRef,
  });

  final DocumentReference<Map<String, dynamic>> catchRef;

  Future<bool> _confirmDelete(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete catch?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  String _fmtTs(dynamic ts) {
    if (ts is Timestamp) {
      return ts.toDate().toLocal().toString().split('.').first;
    }
    return '...';
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: catchRef.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Catch Details')),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text('Error: ${snapshot.error}'),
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
            appBar: AppBar(title: const Text('Catch Details')),
            body: const Center(child: Text('This catch no longer exists.')),
          );
        }

        final species = (data['species'] ?? 'Unknown').toString();
        final water = (data['water'] ?? '').toString();

        final weightKgRaw = data['weightKg'];
        final weightKg = (weightKgRaw is num) ? weightKgRaw.toDouble() : null;

        final lengthCmRaw = data['lengthCm'];
        final lengthCm = (lengthCmRaw is num) ? lengthCmRaw.toDouble() : null;

        final createdAtText = _fmtTs(data['createdAt']);
        final updatedAtText =
            data['updatedAt'] != null ? _fmtTs(data['updatedAt']) : null;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Catch Details'),
            actions: [
              IconButton(
                tooltip: 'Edit',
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
                tooltip: 'Delete',
                icon: const Icon(Icons.delete),
                onPressed: () async {
                  final ok = await _confirmDelete(context);
                  if (!ok) return;

                  try {
                    await catchRef.delete();
                    if (!context.mounted) return;
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Catch deleted')),
                    );
                  } catch (e) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Delete failed: $e')),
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
                          Text('Weight: ${weightKg.toStringAsFixed(2)} kg'),
                        if (lengthCm != null)
                          Text('Length: ${lengthCm.toStringAsFixed(1)} cm'),
                        if (water.isNotEmpty) Text('Water: $water'),
                        const SizedBox(height: 12),
                        Text('Created: $createdAtText'),
                        if (updatedAtText != null) Text('Updated: $updatedAtText'),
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
                  label: const Text('Edit'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
