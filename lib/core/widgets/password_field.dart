import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'app_text_field.dart';

class PasswordField extends StatefulWidget {
  final TextEditingController? controller;
  final String? label;
  final String? hint;
  final String? Function(String?)? validator;

  const PasswordField({
    super.key,
    this.controller,
    this.label = 'Password',
    this.hint,
    this.validator,
  });

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    return AppTextField(
      controller: widget.controller,
      label: widget.label,
      hint: widget.hint ?? 'Min 8 characters',
      obscureText: _obscure,
      validator: widget.validator,
      prefix: const Icon(LucideIcons.lock, size: 18),
      suffix: IconButton(
        icon: Icon(_obscure ? LucideIcons.eye : LucideIcons.eyeOff, size: 18),
        onPressed: () => setState(() => _obscure = !_obscure),
      ),
    );
  }
}
