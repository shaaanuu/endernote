import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../data/storage/storage_entry.dart';
import '../../../../data/storage/storage_service.dart';
import '../../../theme/app_themes.dart';

class EditMode extends StatefulWidget {
  const EditMode({
    super.key,
    required this.entry,
  });

  final StorageEntry entry;

  @override
  State<EditMode> createState() => _EditModeState();
}

class _EditModeState extends State<EditMode> {
  final StorageService _storage = StorageService();

  final FocusNode _focusNode = FocusNode();

  late final Future<String> _contentFuture;

  TextEditingController? _controller;

  Timer? _saveTimer;

  Future<void> _saveQueue = Future<void>.value();

  bool _didRequestFocus = false;

  @override
  void initState() {
    super.initState();

    _contentFuture = _storage.readText(widget.entry);
  }

  @override
  void dispose() {
    _saveTimer?.cancel();

    // Save the last content before disposing the editor.
    if (_controller != null) {
      _queueSave();
      _controller!.dispose();
    }

    _focusNode.dispose();

    super.dispose();
  }

  // Debounced saving.
  void _onTextChanged() {
    _saveTimer?.cancel();

    _saveTimer = Timer(
      const Duration(milliseconds: 350),
      _queueSave,
    );
  }

  // Serialize writes to avoid older content overwriting newer content.
  void _queueSave() {
    final controller = _controller;

    if (controller == null) return;

    final content = controller.text;

    _saveQueue = _saveQueue.then((_) async {
      try {
        await _storage.writeText(
          widget.entry,
          content,
        );
      } catch (error) {
        debugPrint('Error saving note: $error');
      }
    });
  }

  // Insert Markdown formatting around the selected text.
  void _insertFormatting(
    String prefix, [
    String suffix = '',
  ]) {
    final controller = _controller;

    if (controller == null) return;

    final text = controller.text;
    final selection = controller.selection;

    if (!selection.isValid) return;

    if (selection.start != selection.end) {
      final selectedText = text.substring(
        selection.start,
        selection.end,
      );

      controller.value = controller.value.copyWith(
        text: text.replaceRange(
          selection.start,
          selection.end,
          '$prefix$selectedText$suffix',
        ),
        selection: TextSelection.collapsed(
          offset: selection.end + prefix.length + suffix.length,
        ),
      );
    } else {
      controller.value = controller.value.copyWith(
        text: text.replaceRange(
          selection.start,
          selection.start,
          '$prefix$suffix',
        ),
        selection: TextSelection.collapsed(
          offset: selection.start + prefix.length,
        ),
      );
    }

    _focusNode.requestFocus();
  }

  // Handle Enter for automatic Markdown list continuation.
  bool _handleKeyEvent(KeyEvent event) {
    final controller = _controller;

    if (controller == null ||
        event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.enter) {
      return false;
    }

    final text = controller.text;
    final currentPosition = controller.selection.baseOffset;

    if (currentPosition < 0 || currentPosition > text.length) {
      return false;
    }

    final lineStart = text.lastIndexOf('\n', currentPosition - 1) + 1;

    final currentLine = text.substring(
      lineStart,
      currentPosition,
    );

    final checkboxMatch = RegExp(
      r'^(\s*)- \[ \] (.*)$',
    ).firstMatch(currentLine);

    final bulletMatch = RegExp(
      r'^(\s*)- (.*)$',
    ).firstMatch(currentLine);

    final numberedMatch = RegExp(
      r'^(\s*)(\d+)\. (.*)$',
    ).firstMatch(currentLine);

    // Remove an empty checkbox.
    if (checkboxMatch != null && checkboxMatch.group(2)!.trim().isEmpty) {
      final whitespace = checkboxMatch.group(1) ?? '';

      _replaceCurrentLine(
        controller,
        lineStart,
        currentPosition,
        whitespace,
      );

      return true;
    }

    // Remove an empty bullet.
    if (bulletMatch != null && bulletMatch.group(2)!.trim().isEmpty) {
      final whitespace = bulletMatch.group(1) ?? '';

      _replaceCurrentLine(
        controller,
        lineStart,
        currentPosition,
        whitespace,
      );

      return true;
    }

    // Remove an empty numbered item.
    if (numberedMatch != null && numberedMatch.group(3)!.trim().isEmpty) {
      final whitespace = numberedMatch.group(1) ?? '';

      _replaceCurrentLine(
        controller,
        lineStart,
        currentPosition,
        whitespace,
      );

      return true;
    }

    // Continue a checkbox list.
    if (checkboxMatch != null) {
      _insertText(
        '\n${checkboxMatch.group(1) ?? ''}- [ ] ',
      );

      return true;
    }

    // Continue a bullet list.
    if (bulletMatch != null) {
      _insertText(
        '\n${bulletMatch.group(1) ?? ''}- ',
      );

      return true;
    }

    // Continue a numbered list.
    if (numberedMatch != null) {
      final next = int.parse(
            numberedMatch.group(2) ?? '1',
          ) +
          1;

      _insertText(
        '\n${numberedMatch.group(1) ?? ''}$next. ',
      );

      return true;
    }

    return false;
  }

  void _replaceCurrentLine(
    TextEditingController controller,
    int start,
    int end,
    String replacement,
  ) {
    controller.value = controller.value.copyWith(
      text: controller.text.replaceRange(
        start,
        end,
        replacement,
      ),
      selection: TextSelection.collapsed(
        offset: start + replacement.length,
      ),
    );
  }

  void _insertText(String value) {
    final controller = _controller;

    if (controller == null) return;

    final position = controller.selection.baseOffset;

    if (position < 0) return;

    final text = controller.text;

    controller.value = controller.value.copyWith(
      text: text.replaceRange(
        position,
        position,
        value,
      ),
      selection: TextSelection.collapsed(
        offset: position + value.length,
      ),
    );
  }

  Widget _toolbarButton(
    BuildContext context,
    IconData icon,
    String tooltip,
    String prefix, [
    String suffix = '',
  ]) {
    return IconButton(
      onPressed: () => _insertFormatting(
        prefix,
        suffix,
      ),
      icon: Icon(icon),
      tooltip: tooltip,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _contentFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Error reading note: ${snapshot.error}',
              ),
            ),
          );
        }

        _controller ??= TextEditingController(
          text: snapshot.data ?? '',
        )..addListener(_onTextChanged);

        // Auto-focus on desktop only.
        if ((Platform.isLinux || Platform.isWindows) && !_didRequestFocus) {
          _didRequestFocus = true;

          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              _focusNode.requestFocus();
            }
          });
        }

        return ValueListenableBuilder<TextEditingValue>(
          valueListenable: _controller!,
          builder: (context, value, _) {
            return Column(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                    ),
                    child: Focus(
                      autofocus: true,
                      onKeyEvent: (_, event) {
                        return _handleKeyEvent(event)
                            ? KeyEventResult.handled
                            : KeyEventResult.ignored;
                      },
                      child: TextField(
                        scrollPhysics: const BouncingScrollPhysics(),
                        controller: _controller,
                        focusNode: _focusNode,
                        expands: true,
                        minLines: null,
                        maxLines: null,
                        style: const TextStyle(
                          fontFamily: 'JetBrainsMono',
                        ),
                        decoration: InputDecoration(
                          floatingLabelStyle: TextStyle(
                            color: Theme.of(context)
                                .extension<EndernoteColors>()
                                ?.clrText,
                          ),
                          border: InputBorder.none,
                          labelStyle: TextStyle(
                            color: Theme.of(context)
                                .extension<EndernoteColors>()
                                ?.clrText,
                          ),
                          enabledBorder: InputBorder.none,
                        ),
                      ),
                    ),
                  ),
                ),

                // Formatting toolbar.
                Align(
                  alignment: Alignment.bottomRight,
                  child: Container(
                    margin: const EdgeInsets.fromLTRB(
                      12,
                      0,
                      0,
                      12,
                    ),
                    decoration: const BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.only(
                        bottomLeft: Radius.circular(20),
                        topLeft: Radius.circular(20),
                      ),
                    ),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _toolbarButton(
                            context,
                            Icons.format_bold,
                            'Bold',
                            '**',
                            '**',
                          ),
                          _toolbarButton(
                            context,
                            Icons.format_italic,
                            'Italic',
                            '*',
                            '*',
                          ),
                          _toolbarButton(
                            context,
                            Icons.format_underline,
                            'Underline',
                            '__',
                            '__',
                          ),
                          _toolbarButton(
                            context,
                            Icons.strikethrough_s,
                            'Strikethrough',
                            '~~',
                            '~~',
                          ),
                          _toolbarButton(
                            context,
                            Icons.format_list_bulleted,
                            'Bullet List',
                            '- ',
                          ),
                          _toolbarButton(
                            context,
                            Icons.format_list_numbered,
                            'Numbered List',
                            '1. ',
                          ),
                          _toolbarButton(
                            context,
                            Icons.check_box_rounded,
                            'Checkbox',
                            '- [ ] ',
                          ),
                          _toolbarButton(
                            context,
                            Icons.code,
                            'Code Block',
                            '```\n',
                            '\n```',
                          ),
                          _toolbarButton(
                            context,
                            Icons.link,
                            'Link',
                            '[',
                            '](url)',
                          ),
                          _toolbarButton(
                            context,
                            Icons.image,
                            'Image',
                            '![alt text](',
                            ')',
                          ),
                          _toolbarButton(
                            context,
                            Icons.format_quote,
                            'Quote',
                            '> ',
                          ),
                          _toolbarButton(
                            context,
                            Icons.horizontal_rule,
                            'Horizontal Rule',
                            '\n---\n',
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
