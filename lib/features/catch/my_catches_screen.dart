import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'catch_details_screen.dart';
import 'edit_catch_screen.dart';
import 'upload_queue_service.dart';

class MyCatchesScreen extends StatefulWidget {
  const MyCatchesScreen({super.key});

  @override
  State<MyCatchesScreen> createState() => _MyCatchesScreenState();
}

class _MyCatchesScreenState extends State<MyCatchesScreen> {
  bool _retrying = false;

  @override
  void initState() {
    super.initState();
    // Best-effort processing when opening the screen
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await UploadQueueService.instance.processQueue();
    });
  }

  Future<void> _retryUploads() async {
    if (_retrying) return;
    setState(() => _retrying = true);
    try {
      await UploadQueueService.instance.processQueue();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Retry finished')),
      );
    } finally {
      if (mounted) setState(() => _retrying = false);
    }
  }

  Future<bool> _confirmDelete(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete catch?'),
        content: const Text('This action cannot be undone.'),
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

  Widget _buildThumbnailWithStatus({
    required String? photoUrl,
    required String? uploadStatus,
  }) {
    final base = (photoUrl == null || photoUrl.isEmpty)
        ? Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.black12,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.photo, size: 20),
          )
        : ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              photoUrl,
              width: 48,
              height: 48,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                return const SizedBox(
                  width: 48,
                  height: 48,
                  child: Center(
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                );
              },
              errorBuilder: (_, __, ___) {
                return Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.black12,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.broken_image, size: 20),
                );
              },
            ),
          );

    IconData? badge;
    if (uploadStatus == 'pending') badge = Icons.schedule;
    if (uploadStatus == 'failed') badge = Icons.warning_amber_rounded;

    if (badge == null) return base;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        base,
        Positioned(
          right: -6,
          bottom: -6,
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              shape: BoxShape.circle,
              boxShadow: const [
                BoxShadow(
                  blurRadius: 6,
                  spreadRadius: 0,
                  offset: Offset(0, 2),
                )
              ],
            ),
            child: Icon(badge, size: 16),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.photo_camera, size: 56),
            const SizedBox(height: 12),
            Text(
              'No catches yet',
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              'Tap the + button to take a photo and save your catch.',
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser!;
    final query = FirebaseFirestore.instance
        .collection('catches')
        .where('uid', isEqualTo: user.uid)
        .orderBy('createdAt', descending: true);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Catches'),
        actions: [
          IconButton(
            tooltip: 'Retry uploads',
            onPressed: _retrying ? null : _retryUploads,
            icon: _retrying
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
          )
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: query.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text('Error: ${snapshot.error}'),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return _buildEmptyState(context);
          }

          return ListView.separated(
            itemCount: docs.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data();

              final species = (data['species'] ?? 'Unknown').toString();
              final photoUrl = data['photoUrl'] as String?;
              final uploadStatus = data['uploadStatus'] as String?;
              final caughtAt = data['caughtAt'] as Timestamp?;

              final dateText = caughtAt == null
                  ? ''
                  : caughtAt.toDate().toLocal().toString().split(' ').first;

              return ListTile(
                leading: _buildThumbnailWithStatus(
                  photoUrl: photoUrl,
                  uploadStatus: uploadStatus,
                ),
                title: Text(species),
                subtitle:
                    dateText.isEmpty ? null : Text('Caught on $dateText'),
                trailing: PopupMenuButton<String>(
                  onSelected: (value) async {
                    if (value == 'edit') {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => EditCatchScreen(
                            catchRef: doc.reference,
                            initialData: data,
                          ),
                        ),
                      );
                    } else if (value == 'delete') {
                      final ok = await _confirmDelete(context);
                      if (ok) {
                        await doc.reference.delete(); // Cloud Function already deletes storage photo
                      }
                    }
                  },
                  itemBuilder: (ctx) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CatchDetailsScreen(
                        catchRef: doc.reference,
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
