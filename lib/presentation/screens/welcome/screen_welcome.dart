import 'package:flutter/material.dart';
import 'package:iconsax_linear/iconsax_linear.dart';
import 'package:isar_community/isar.dart';
import 'package:path/path.dart' as p;

import '../../../data/models/chest_record.dart';
import '../../../data/storage/storage_entry.dart';
import '../../../data/storage/storage_service.dart';
import '../../theme/app_themes.dart';
import '../../widgets/custom_dialog.dart';
import '../../widgets/custom_fab.dart';

bool _isValidName(String name) {
  return name.isNotEmpty &&
      name != '.' &&
      name != '..' &&
      !name.contains('/') &&
      !name.contains(r'\');
}

class ScreenWelcome extends StatelessWidget {
  const ScreenWelcome({
    super.key,
    required this.isar,
  });

  final Isar isar;

  @override
  Widget build(BuildContext context) {
    final storage = StorageService();

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 27,
              vertical: 73,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Welcome to',
                  style: TextStyle(
                    height: 0.6,
                    fontFamily: 'SourceSans3Light',
                    fontSize: 38,
                    letterSpacing: 0.57,
                  ),
                ),
                const Text(
                  'Endernote',
                  style: TextStyle(
                    fontSize: 38,
                    fontFamily: 'SourceSans3Bold',
                    letterSpacing: 0.57,
                  ),
                ),
                const SizedBox(height: 32),
                Text(
                  'Chests keep your notes\norganized and safe.',
                  style: TextStyle(
                    height: 1.1,
                    color: Theme.of(context)
                        .extension<EndernoteColors>()
                        ?.clrTextSecondary,
                    fontFamily: 'SourceSans3Light',
                    fontSize: 20,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 56),
                Center(
                  child: TextButton.icon(
                    icon: const Icon(
                      IconsaxLinear.add,
                      size: 24,
                    ),
                    label: const Text(
                      'Create new chest',
                      style: TextStyle(fontSize: 14),
                    ),
                    onPressed: () => _createNewChest(
                      context,
                      storage,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: TextButton.icon(
                    icon: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4),
                      child: Icon(
                        IconsaxLinear.folder_2,
                        size: 16,
                      ),
                    ),
                    label: const Text(
                      'Open existing folder as chest',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14),
                    ),
                    onPressed: () => _openExistingChest(
                      context,
                      storage,
                    ),
                  ),
                ),
                const SizedBox(height: 64),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Recent chests:',
                      style: TextStyle(fontSize: 16),
                    ),
                    InkResponse(
                      radius: 20,
                      onTap: () => Navigator.pushNamed(
                        context,
                        '/chest-room',
                      ),
                      child: const Icon(IconsaxLinear.more),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                FutureBuilder<List<ChestRecord>>(
                  future: isar.chestRecords.where().sortByTsDesc().findAll(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return _recentContainer(
                        context,
                        const Center(
                          child: CircularProgressIndicator(),
                        ),
                      );
                    }

                    if (snapshot.hasError) {
                      return _recentContainer(
                        context,
                        const Center(
                          child: Text('Error loading chests'),
                        ),
                      );
                    }

                    final records = snapshot.data ?? [];

                    if (records.isEmpty) {
                      return _recentContainer(
                        context,
                        Center(
                          child: Text(
                            'No recent chests yet...',
                            style: TextStyle(
                              fontSize: 14,
                              color: Theme.of(context)
                                  .extension<EndernoteColors>()
                                  ?.clrTextSecondary
                                  .withAlpha(157),
                            ),
                          ),
                        ),
                      );
                    }

                    return Material(
                      color: Theme.of(context)
                          .extension<EndernoteColors>()
                          ?.clrSecondary,
                      borderRadius: BorderRadius.circular(10),
                      clipBehavior: Clip.antiAlias,
                      child: ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: records.length > 3 ? 3 : records.length,
                        itemBuilder: (context, index) {
                          final record = records[index];

                          return FutureBuilder<StorageEntry?>(
                            future: storage.stat(record.path),
                            builder: (context, entrySnapshot) {
                              final entry = entrySnapshot.data;

                              return ListTile(
                                title: Text(
                                  entry?.name ?? p.basename(record.path),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 18),
                                ),
                                subtitle: Text(
                                  entry == null
                                      ? 'Folder access needs to be renewed'
                                      : 'Shared Markdown folder',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Theme.of(context)
                                        .extension<EndernoteColors>()
                                        ?.clrTextSecondary
                                        .withAlpha(128),
                                  ),
                                ),
                                trailing: Text(
                                  _shortTimeAgo(record.ts),
                                  style: TextStyle(
                                    fontFamily: 'SourceSans3Light',
                                    fontSize: 12,
                                    fontStyle: FontStyle.italic,
                                    color: Theme.of(context)
                                        .extension<EndernoteColors>()
                                        ?.clrTextSecondary
                                        .withAlpha(179),
                                  ),
                                ),
                                onTap: entry == null
                                    ? () => _openExistingChest(
                                          context,
                                          storage,
                                        )
                                    : () => _saveAndOpen(
                                          context,
                                          entry,
                                        ),
                              );
                            },
                          );
                        },
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: CustomChestFAB(
        isar: isar,
        storage: storage,
      ),
    );
  }

  Widget _recentContainer(
    BuildContext context,
    Widget child,
  ) {
    return Material(
      color: Theme.of(context).extension<EndernoteColors>()?.clrSecondary,
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        height: 150,
        child: child,
      ),
    );
  }

  Future<void> _openExistingChest(
    BuildContext context,
    StorageService storage,
  ) async {
    try {
      final selected = await storage.pickDirectory();

      if (selected == null || !context.mounted) return;

      await _saveAndOpen(context, selected);
    } catch (error) {
      _showError(context, error);
    }
  }

  Future<void> _createNewChest(
    BuildContext context,
    StorageService storage,
  ) async {
    StorageEntry? createdChest;

    await showDialog<void>(
      context: context,
      builder: (_) => CustomDialog(
        icon: IconsaxLinear.box,
        label: 'Chest',
        onCreate: (rawName) async {
          final name = rawName.trim();

          if (!_isValidName(name)) {
            _showError(context, 'Enter a valid chest name.');
            return false;
          }

          try {
            final parent = await storage.pickDirectory();

            if (parent == null || !context.mounted) {
              return false;
            }

            final entries = await storage.listDirectory(parent.uri);

            if (entries.any((entry) => entry.name == name)) {
              throw StateError(
                'A chest with this name already exists.',
              );
            }

            final chest = await storage.createDirectory(
              parent.uri,
              name,
            );

            if (!context.mounted) return false;

            await _saveChest(chest);

            createdChest = chest;
            return true;
          } catch (error) {
            _showError(context, error);
            return false;
          }
        },
      ),
    );

    if (!context.mounted || createdChest == null) return;

    _openChest(context, createdChest!);
  }

  Future<void> _saveChest(StorageEntry chest) async {
    await isar.writeTxn(() async {
      await isar.chestRecords.put(
        ChestRecord(
          path: chest.uri,
          ts: DateTime.now().millisecondsSinceEpoch,
        ),
      );
    });
  }

  Future<void> _saveAndOpen(
    BuildContext context,
    StorageEntry chest,
  ) async {
    await _saveChest(chest);

    if (!context.mounted) return;

    _openChest(context, chest);
  }

  void _openChest(
    BuildContext context,
    StorageEntry chest,
  ) {
    Navigator.pushNamedAndRemoveUntil(
      context,
      '/chest-view',
      (route) => false,
      arguments: {
        'currentEntry': chest,
        'rootEntry': chest,
        'ancestors': <StorageEntry>[chest],
      },
    );
  }

  String _shortTimeAgo(int timestamp) {
    final difference = DateTime.now().difference(
      DateTime.fromMillisecondsSinceEpoch(timestamp),
    );

    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    }

    if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    }

    if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    }

    return '${difference.inSeconds}s ago';
  }

  void _showError(
    BuildContext context,
    Object error,
  ) {
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error.toString()),
      ),
    );
  }
}
