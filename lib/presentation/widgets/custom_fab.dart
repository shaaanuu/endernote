import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';
import 'package:iconsax_linear/iconsax_linear.dart';
import 'package:isar_community/isar.dart';

import '../../bloc/file/file_bloc.dart';
import '../../bloc/file/file_events.dart';
import '../../data/models/chest_record.dart';
import '../../data/storage/storage_entry.dart';
import '../../data/storage/storage_service.dart';
import '../theme/app_themes.dart';
import 'custom_dialog.dart';

bool _isValidName(String name) {
  return name.isNotEmpty &&
      name != '.' &&
      name != '..' &&
      !name.contains('/') &&
      !name.contains(r'\');
}

void _showMessage(BuildContext context, String message) {
  if (!context.mounted) return;

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message)),
  );
}

class CustomFAB extends StatefulWidget {
  const CustomFAB({
    super.key,
    required this.directory,
  });

  final StorageEntry directory;

  @override
  State<CustomFAB> createState() => _CustomFABState();
}

class _CustomFABState extends State<CustomFAB> {
  final StorageService _storage = StorageService();
  final ValueNotifier<bool> _isDialOpen = ValueNotifier(false);

  @override
  void dispose() {
    _isDialOpen.dispose();
    super.dispose();
  }

  Future<void> _showEntryDialog({
    required bool isDirectory,
  }) async {
    final icon =
        isDirectory ? IconsaxLinear.folder : IconsaxLinear.document_text_1;

    final label = isDirectory ? 'Folder' : 'Note';

    await showDialog<void>(
      context: context,
      builder: (_) => CustomDialog(
        icon: icon,
        label: label,
        onCreate: (name) => _createEntry(
          name,
          isDirectory: isDirectory,
        ),
      ),
    );
  }

  Future<bool> _createEntry(
    String rawName, {
    required bool isDirectory,
  }) async {
    final name = rawName.trim();
    final directory = widget.directory;

    if (!_isValidName(name)) {
      _showMessage(context, 'Enter a valid name.');
      return false;
    }

    if (!directory.isDirectory) {
      _showMessage(context, 'Cannot create an entry inside a file.');
      return false;
    }

    try {
      final entryName = isDirectory
          ? name
          : name.toLowerCase().endsWith('.md')
              ? name
              : '$name.md';

      final entries = await _storage.listDirectory(directory.uri);

      if (entries.any((entry) => entry.name == entryName)) {
        throw StateError('An entry with this name already exists.');
      }

      if (isDirectory) {
        await _storage.createDirectory(directory.uri, entryName);
      } else {
        await _storage.createFile(directory.uri, entryName);
      }
    } catch (error) {
      _showMessage(context, error.toString());
      return false;
    }

    if (mounted) {
      try {
        context.read<FileBloc>().add(
              LoadFiles(directory.uri),
            );
      } catch (error) {
        _showMessage(context, error.toString());
      }
    }

    return true;
  }

  SpeedDialChild _buildDialChild({
    required IconData icon,
    required String label,
    required bool isDirectory,
  }) {
    final colors = Theme.of(context).extension<EndernoteColors>();

    return SpeedDialChild(
      child: Icon(icon),
      label: label,
      backgroundColor: colors?.clrSecondary,
      foregroundColor: colors?.clrText,
      labelBackgroundColor: colors?.clrSecondary,
      onTap: () => _showEntryDialog(isDirectory: isDirectory),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<EndernoteColors>();

    return SpeedDial(
      shape: RoundedSuperellipseBorder(
        borderRadius: BorderRadiusGeometry.circular(16),
      ),
      overlayColor: colors?.clrBase,
      openCloseDial: _isDialOpen,
      children: [
        _buildDialChild(
          icon: IconsaxLinear.folder,
          label: 'Folder',
          isDirectory: true,
        ),
        _buildDialChild(
          icon: IconsaxLinear.document_text_1,
          label: 'Note',
          isDirectory: false,
        ),
      ],
      child: const Icon(IconsaxLinear.add),
    );
  }
}

class CustomChestFAB extends StatefulWidget {
  CustomChestFAB({
    super.key,
    required this.isar,
    StorageService? storage,
  }) : storage = storage ?? StorageService();

  final Isar isar;
  final StorageService storage;

  @override
  State<CustomChestFAB> createState() => _CustomChestFABState();
}

class _CustomChestFABState extends State<CustomChestFAB> {
  final ValueNotifier<bool> _isDialOpen = ValueNotifier(false);

  Isar get isar => widget.isar;
  StorageService get storage => widget.storage;

  @override
  void dispose() {
    _isDialOpen.dispose();
    super.dispose();
  }

  Future<void> _saveChest(StorageEntry entry) async {
    final existing =
        await isar.chestRecords.filter().pathEqualTo(entry.uri).findFirst();

    if (existing != null) return;

    await isar.writeTxn(() async {
      await isar.chestRecords.put(
        ChestRecord(
          path: entry.uri,
          ts: DateTime.now().millisecondsSinceEpoch,
        ),
      );
    });
  }

  void _openChest(StorageEntry entry) {
    Navigator.pushNamed(
      context,
      '/chest-view',
      arguments: {
        'currentEntry': entry,
        'rootEntry': entry,
        'ancestors': <StorageEntry>[entry],
      },
    );
  }

  Future<void> _pickChest() async {
    try {
      final entry = await storage.pickDirectory();

      if (entry == null || !mounted) return;

      await _saveChest(entry);

      if (!mounted) return;

      _openChest(entry);
    } catch (error) {
      _showMessage(context, error.toString());
    }
  }

  Future<void> _showCreateChestDialog() async {
    StorageEntry? createdChest;

    await showDialog<void>(
      context: context,
      builder: (_) => CustomDialog(
        icon: IconsaxLinear.box,
        label: 'Chest',
        onCreate: (name) async {
          createdChest = await _createChest(name);
          return createdChest != null;
        },
      ),
    );

    if (!mounted || createdChest == null) return;

    _openChest(createdChest!);
  }

  Future<StorageEntry?> _createChest(String rawName) async {
    final name = rawName.trim();

    if (!_isValidName(name)) {
      _showMessage(context, 'Enter a valid name.');
      return null;
    }

    try {
      final parent = await storage.pickDirectory();

      if (parent == null || !mounted) return null;

      final entries = await storage.listDirectory(parent.uri);

      if (entries.any((entry) => entry.name == name)) {
        throw StateError('A chest with this name already exists.');
      }

      final chest = await storage.createDirectory(parent.uri, name);

      if (!mounted) return null;

      await _saveChest(chest);

      return mounted ? chest : null;
    } catch (error) {
      _showMessage(context, error.toString());
      return null;
    }
  }

  SpeedDialChild _buildDialChild({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final colors = Theme.of(context).extension<EndernoteColors>();

    return SpeedDialChild(
      child: Icon(icon),
      label: label,
      backgroundColor: colors?.clrSecondary,
      foregroundColor: colors?.clrText,
      labelBackgroundColor: colors?.clrSecondary,
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<EndernoteColors>();

    return SpeedDial(
      shape: RoundedSuperellipseBorder(
        borderRadius: BorderRadiusGeometry.circular(16),
      ),
      overlayColor: colors?.clrBase,
      openCloseDial: _isDialOpen,
      children: [
        _buildDialChild(
          icon: IconsaxLinear.box_1,
          label: 'Open chest',
          onTap: _pickChest,
        ),
        _buildDialChild(
          icon: IconsaxLinear.box,
          label: 'New chest',
          onTap: _showCreateChestDialog,
        ),
      ],
      child: const Icon(IconsaxLinear.add),
    );
  }
}
