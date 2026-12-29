import 'package:flutter/material.dart';
import '../../core/constants/app_palette.dart';

class AppWidgets {
  AppWidgets._();

  static Widget buildSettingsCard({
    required BuildContext context,
    required List<Widget> children,
    double borderRadius = 16,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: Column(
        children: children,
      ),
    );
  }

  static Widget buildSettingsItem({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: AppPalette.textSecondary, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  Text(subtitle,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: AppPalette.textHint)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right,
                color: AppPalette.textHint, size: 20),
          ],
        ),
      ),
    );
  }

  static Widget buildNavItem({
    required BuildContext context,
    required IconData icon,
    required String label,
    required int index,
    required int currentIndex,
  }) {
    final isSelected = currentIndex == index;
    return GestureDetector(
      onTap: () {},
      child: Container(
        width: 64,
        height: 56,
        decoration: BoxDecoration(
          color: isSelected
              ? AppPalette.primary.withValues(alpha: 0.15)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                color: isSelected ? AppPalette.primary : AppPalette.textHint,
                size: 24),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? AppPalette.primary : AppPalette.textHint,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
