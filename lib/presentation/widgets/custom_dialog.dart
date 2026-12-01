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
  final Future<bool> Function(String name) onCreate;

  @override
  State<CustomDialog> createState() => _CustomDialogState();
}

class _CustomDialogState extends State<CustomDialog> {
  String _name = '';
  bool _isCreating = false;

  Future<void> _submit() async {
    if (_isCreating) return;

    setState(() => _isCreating = true);

    try {
      final created = await widget.onCreate(_name);

      if (!mounted) return;

      if (created) {
        FocusManager.instance.primaryFocus?.unfocus();
        Navigator.of(context, rootNavigator: true).pop();
      } else {
        setState(() => _isCreating = false);
      }
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );

      setState(() => _isCreating = false);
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
          autofocus: true,
          textInputAction: TextInputAction.done,
          onChanged: (value) => _name = value,
          onSubmitted: (_) => _submit(),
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
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isCreating
              ? null
              : () => Navigator.of(context, rootNavigator: true).pop(),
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
