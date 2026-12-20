import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../theme.dart';
import '../tokens/tokens.dart';

/// Single-line or multi-line input on the SUI `surfaceContainer` fill.
/// Mirrors the Compose `TextField`.
class SuiTextField extends StatelessWidget {
  const SuiTextField({
    super.key,
    this.controller,
    this.initialValue,
    this.onChanged,
    this.onSubmitted,
    this.placeholder = '',
    this.maxLines = 1,
    this.enabled = true,
    this.leading,
    this.trailing,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.focusNode,
    this.autofocus = false,
  });

  final TextEditingController? controller;
  final String? initialValue;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final String placeholder;
  final int maxLines;
  final bool enabled;
  final Widget? leading;
  final Widget? trailing;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final FocusNode? focusNode;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final theme = context.suiTheme;
    final colors = theme.colors;
    final radius = BorderRadius.circular(SuiTokens.radius.lg);

    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: color, width: width),
    );

    return TextField(
      controller: controller,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      maxLines: maxLines,
      enabled: enabled,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      inputFormatters: inputFormatters,
      focusNode: focusNode,
      autofocus: autofocus,
      style: theme.textStyles.body1.copyWith(
        color: enabled
            ? colors.onSurfaceContainer
            : colors.onSurfaceContainerVariant,
      ),
      cursorColor: colors.primary,
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: colors.surfaceContainer,
        hintText: placeholder,
        hintStyle: theme.textStyles.body1.copyWith(
          color: colors.onSurfaceContainerVariant.withValues(alpha: 0.55),
        ),
        prefixIcon: leading,
        suffixIcon: trailing,
        prefixIconConstraints: const BoxConstraints(
          minWidth: 40,
          minHeight: 40,
        ),
        suffixIconConstraints: const BoxConstraints(
          minWidth: 40,
          minHeight: 40,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 16,
        ),
        constraints: const BoxConstraints(minHeight: 52),
        border: border(Colors.transparent, 0),
        enabledBorder: border(Colors.transparent, 0),
        disabledBorder: border(Colors.transparent, 0),
        focusedBorder: border(colors.primary, 2),
        errorBorder: border(colors.error, 1.5),
        focusedErrorBorder: border(colors.error, 2),
      ),
    );
  }
}
