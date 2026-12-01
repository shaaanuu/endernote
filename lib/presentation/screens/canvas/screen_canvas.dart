import 'package:flutter/material.dart';
import 'package:iconsax_linear/iconsax_linear.dart';

import '../../../data/storage/storage_entry.dart';
import '../../../data/storage/storage_service.dart';
import '../../theme/app_themes.dart';
import 'edit_mode/edit_mode.dart';
import 'preview_mode/preview_mode.dart';

class ScreenCanvas extends StatelessWidget {
  ScreenCanvas({super.key});

  final StorageService _storage = StorageService();

  @override
  Widget build(BuildContext context) {
    final argument = ModalRoute.of(context)?.settings.arguments;

    // New SAF-compatible route.
    if (argument is StorageEntry) {
      return _Canvas(entry: argument);
    }

    // Backwards compatibility for desktop routes passing paths.
    if (argument is String) {
      return FutureBuilder<StorageEntry?>(
        future: _storage.stat(argument),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(
                child: CircularProgressIndicator(),
              ),
            );
          }

          if (snapshot.data == null) {
            return const Scaffold(
              body: Center(
                child: Text(
                  'Cannot access this note. Reopen it from its folder.',
                ),
              ),
            );
          }

          return _Canvas(
            entry: snapshot.data!,
          );
        },
      );
    }

    return const Scaffold(
      body: Center(
        child: Text('No note was selected.'),
      ),
    );
  }
}

class _Canvas extends StatefulWidget {
  const _Canvas({
    required this.entry,
  });

  final StorageEntry entry;

  @override
  State<_Canvas> createState() => _CanvasState();
}

class _CanvasState extends State<_Canvas> {
  final ValueNotifier<bool> _editMode = ValueNotifier<bool>(true);

  final StorageService _storage = StorageService();

  @override
  void initState() {
    super.initState();

    _storage.readText(widget.entry).then<void>(
      (content) {
        if (mounted) {
          _editMode.value = content.isEmpty;
        }
      },
      onError: (Object error) {
        debugPrint('Could not inspect note content: $error');
      },
    );
  }

  @override
  void dispose() {
    _editMode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: _editMode,
      builder: (context, isEditing, _) {
        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            toolbarHeight: 80,
            title: Container(
              decoration: BoxDecoration(
                color: Colors.black.withAlpha(80),
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.all(3),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      IconsaxLinear.arrow_left_1,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      widget.entry.name.toLowerCase().endsWith('.md')
                          ? widget.entry.name.substring(
                              0,
                              widget.entry.name.length - 3,
                            )
                          : widget.entry.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'JetBrainsMono',
                        color: Theme.of(context)
                            .extension<EndernoteColors>()
                            ?.clrText,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      isEditing ? IconsaxLinear.book_1 : IconsaxLinear.edit_2,
                    ),
                    tooltip: isEditing ? 'Preview' : 'Edit',
                    onPressed: () {
                      _editMode.value = !_editMode.value;
                    },
                  ),
                ],
              ),
            ),
          ),
          body: isEditing
              ? EditMode(entry: widget.entry)
              : PreviewMode(entry: widget.entry),
        );
      },
    );
  }
}
