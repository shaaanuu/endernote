import 'package:flutter/material.dart';
import 'package:iconsax_linear/iconsax_linear.dart';
import 'package:path/path.dart' as p;

import '../../data/storage/storage_service.dart';
import '../theme/app_themes.dart';

void showContextMenu(
  BuildContext context,
  String entityPath,
  bool isFolder,
  String searchQuery,
) {
  final menuItems = <PopupMenuEntry<String>>[
    const PopupMenuItem(
      value: 'rename',
      child: ListTile(
        leading: Icon(IconsaxLinear.edit_2),
        title: Text('Rename'),
      ),
    ),
    const PopupMenuItem(
      value: 'delete',
      child: ListTile(
        leading: Icon(IconsaxLinear.folder_cross),
        title: Text('Delete'),
      ),
    ),
  ];

  if (isFolder) {
    menuItems.addAll([
      const PopupMenuItem(
        value: 'new_folder',
        child: ListTile(
          leading: Icon(IconsaxLinear.folder_open),
          title: Text('New Folder'),
        ),
      ),
      const PopupMenuItem(
        value: 'new_file',
        child: ListTile(
          leading: Icon(IconsaxLinear.add_square),
          title: Text('New File'),
        ),
      ),
    ]);
  }

  showMenu<String>(
    color: Theme.of(context).extension<EndernoteColors>()?.clrBase,
    context: context,
    position: const RelativeRect.fromLTRB(
      100,
      100,
      100,
      100,
    ),
    items: menuItems,
  ).then((value) async {
    if (!context.mounted || value == null) return;

    switch (value) {
      case 'rename':
        await _renameEntity(
          context,
          entityPath,
          isFolder,
        );
        break;

      case 'delete':
        await _deleteEntity(
          context,
          entityPath,
        );
        break;

      case 'new_folder':
        await _createEntity(
          context,
          entityPath,
          isFolder: true,
        );
        break;

      case 'new_file':
        await _createEntity(
          context,
          entityPath,
          isFolder: false,
        );
        break;
    }
  });
}

Future<void> _createEntity(
  BuildContext context,
  String parentUri, {
  required bool isFolder,
}) async {
  final controller = TextEditingController();

  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      Future<void> submit() async {
        var name = controller.text.trim();

        if (name.isEmpty) return;

        if (!isFolder && !name.toLowerCase().endsWith('.md')) {
          name = '$name.md';
        }

        try {
          final storage = StorageService();

          if (isFolder) {
            await storage.createDirectory(
              parentUri,
              name,
            );
          } else {
            await storage.createFile(
              parentUri,
              name,
            );
          }

          if (dialogContext.mounted) {
            Navigator.pop(dialogContext);
          }
        } catch (error) {
          _showError(context, error);
        }
      }

      return AlertDialog(
        backgroundColor:
            Theme.of(context).extension<EndernoteColors>()?.clrBase,
        title: Text(
          isFolder ? 'New Folder' : 'New File',
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            hintText: isFolder ? 'Folder name' : 'File name',
            hintStyle: const TextStyle(
              color: Colors.grey,
            ),
          ),
          onSubmitted: (_) => submit(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: submit,
            child: const Text('Create'),
          ),
        ],
      );
    },
  );

  controller.dispose();
}

Future<void> _renameEntity(
  BuildContext context,
  String entityUri,
  bool isFolder,
) async {
  final storage = StorageService();

  try {
    final entry = await storage.stat(entityUri);

    if (entry == null || !context.mounted) {
      _showError(
        context,
        'This item is no longer available.',
      );
      return;
    }

    final controller = TextEditingController(
      text: isFolder ? entry.name : p.basenameWithoutExtension(entry.name),
    );

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        Future<void> rename() async {
          final value = controller.text.trim();

          if (value.isEmpty) return;

          final extension = isFolder ? '' : p.extension(entry.name);

          try {
            await storage.rename(
              entry,
              '$value$extension',
            );

            if (dialogContext.mounted) {
              Navigator.pop(dialogContext);
            }
          } catch (error) {
            _showError(context, error);
          }
        }

        return AlertDialog(
          backgroundColor:
              Theme.of(context).extension<EndernoteColors>()?.clrBase,
          title: const Text('Rename'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: InputDecoration(
              hintText: 'New name for ${entry.name}',
              hintStyle: const TextStyle(
                color: Colors.grey,
              ),
            ),
            onSubmitted: (_) => rename(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: rename,
              child: const Text('Rename'),
            ),
          ],
        );
      },
    );

    controller.dispose();
  } catch (error) {
    _showError(context, error);
  }
}

Future<void> _deleteEntity(
  BuildContext context,
  String entityUri,
) async {
  final storage = StorageService();

  try {
    final entry = await storage.stat(entityUri);

    if (entry == null || !context.mounted) {
      _showError(
        context,
        'This item is no longer available.',
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor:
            Theme.of(context).extension<EndernoteColors>()?.clrBase,
        title: const Text('Delete'),
        content: Text(
          'Delete "${entry.name}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(
              dialogContext,
              false,
            ),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(
              dialogContext,
              true,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await storage.delete(entry);
  } catch (error) {
    _showError(context, error);
  }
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
