import 'package:flutter/material.dart';
import '../../core/constants/app_palette.dart';
import '../../core/models/project_model.dart';

class ProjectWidgets {
  ProjectWidgets._();

  static Widget buildProjectCard({
    required BuildContext context,
    required ProjectModel project,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppPalette.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppPalette.surfaceHigher,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.videocam,
                  color: AppPalette.primary, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    project.name,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${project.duration.toStringAsFixed(1)}s',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppPalette.textHint,
                        ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.more_vert, color: AppPalette.textHint, size: 20),
          ],
        ),
      ),
    );
  }

  static Widget buildRecentProjectItem({
    required BuildContext context,
    required String projectName,
    required String date,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppPalette.surface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(Icons.videocam, color: AppPalette.primary, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    projectName,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    date,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppPalette.textHint,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
