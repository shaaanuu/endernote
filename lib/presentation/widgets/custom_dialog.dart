import 'package:flutter/material.dart';

import '../theme/app_themes.dart';

class CustomDialog extends StatefulWidget {
  const CustomDialog({
    super.key,
    required this.icon,
    required this.label,
    required this.onCreate,
  });

  final IconData icon;
  final String label;
  final Future<void> Function(String name) onCreate;

  @override
  State<CustomDialog> createState() => _CustomDialogState();
}

class _CustomDialogState extends State<CustomDialog> {
  late final TextEditingController _controller;
  bool _isCreating = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isCreating) return;

    setState(() => _isCreating = true);

    try {
      await widget.onCreate(_controller.text);
    } finally {
      if (mounted) {
        setState(() => _isCreating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<EndernoteColors>();

    return AlertDialog(
      actionsPadding: const EdgeInsets.all(16),
      contentPadding: const EdgeInsets.all(16),
      backgroundColor: colors?.clrBase,
      content: Container(
        decoration: BoxDecoration(
          color: colors?.clrSecondary,
          borderRadius: BorderRadius.circular(10),
        ),
        child: TextField(
          controller: _controller,
          autofocus: true,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            hintText: '${widget.label} name',
            hintStyle: TextStyle(
              color: colors?.clrTextSecondary.withAlpha(179),
            ),
            suffixIcon: Icon(widget.icon),
            suffixIconColor: colors?.clrTextSecondary.withAlpha(179),
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            contentPadding: const EdgeInsets.all(16),
          ),
          onSubmitted: (_) => _submit(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isCreating
              ? null
              : () {
                  FocusScope.of(context).unfocus();
                  Navigator.pop(context);
                },
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _isCreating ? null : _submit,
          child: const Text('Create'),
        ),
      ],
    );
  }
}
