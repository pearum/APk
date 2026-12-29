import 'package:flutter/material.dart';
import '../../core/constants/app_palette.dart';

class ControlWidgets {
  ControlWidgets._();

  static Widget buildTextButton({
    required BuildContext context,
    required String text,
    required VoidCallback onTap,
    Color? textColor,
  }) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: textColor ?? AppPalette.textHint,
      ),
      child: Text(text),
    );
  }

  static Widget buildElevatedButton({
    required BuildContext context,
    required String text,
    required VoidCallback onTap,
    Color? backgroundColor,
    Color? foregroundColor,
  }) {
    return ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: backgroundColor ?? AppPalette.primary,
        foregroundColor: foregroundColor ?? Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Text(text),
    );
  }

  static Widget buildOutlinedButton({
    required BuildContext context,
    required String text,
    required VoidCallback onTap,
    Color? borderColor,
    Color? foregroundColor,
  }) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: foregroundColor ?? AppPalette.textPrimary,
        side: BorderSide(color: borderColor ?? AppPalette.divider),
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Text(text),
    );
  }

  static Widget buildChip({
    required BuildContext context,
    required String label,
    bool isSelected = false,
    VoidCallback? onTap,
  }) {
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => onTap?.call(),
      backgroundColor: AppPalette.surfaceHigher,
      selectedColor: AppPalette.primary,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : AppPalette.textSecondary,
      ),
    );
  }
}
