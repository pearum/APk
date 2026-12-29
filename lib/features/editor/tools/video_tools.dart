import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/clip_model.dart';
import '../../../core/models/filter_model.dart';
import '../../../core/models/project_model.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_palette.dart';
import '../editor_state.dart';

class SpeedControlPanel extends ConsumerWidget {
  const SpeedControlPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final editorState = ref.watch(editorStateProvider);
    final clip = editorState.getSelectedClip();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Speed',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _speedLabels.length,
              itemBuilder: (context, index) {
                final label = _speedLabels[index];
                final speed = _speedValues[index];
                final isSelected = clip?.speed == speed;
                return GestureDetector(
                  onTap: () {
                    if (clip != null) {
                      ref
                          .read(editorStateProvider.notifier)
                          .updateClipSpeed(clip.id, speed);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    margin: const EdgeInsets.only(bottom: 4),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppPalette.primary
                          : AppPalette.surfaceHigher,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        color: isSelected
                            ? Colors.white
                            : AppPalette.textSecondary,
                        fontWeight:
                            isSelected ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          if (clip != null && clip.speed != 1.0)
            Row(
              children: [
                const Icon(Icons.speed, size: 16, color: AppPalette.warning),
                const SizedBox(width: 8),
                Text(
                  'Speed ramp active',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppPalette.warning,
                      ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  static const List<String> _speedLabels = [
    '0.1x',
    '0.25x',
    '0.5x',
    '1x',
    '1.25x',
    '1.5x',
    '2x',
    '3x',
    '4x',
    '5x',
    '8x',
    '10x',
  ];
  static const List<double> _speedValues = [
    0.1,
    0.25,
    0.5,
    1.0,
    1.25,
    1.5,
    2.0,
    3.0,
    4.0,
    5.0,
    8.0,
    10.0,
  ];
}

class TransformPanel extends ConsumerWidget {
  const TransformPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Transform',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 16),
          _buildToolGrid(context, ref),
        ],
      ),
    );
  }

  Widget _buildToolGrid(BuildContext context, WidgetRef ref) {
    final tools = [
      _ToolItem(icon: Icons.crop, label: 'Crop', onTap: () {}),
      _ToolItem(icon: Icons.rotate_right, label: 'Rotate', onTap: () {}),
      _ToolItem(icon: Icons.flip, label: 'Flip', onTap: () {}),
      _ToolItem(icon: Icons.aspect_ratio, label: 'Aspect', onTap: () {}),
      _ToolItem(icon: Icons.center_focus_strong, label: 'Align', onTap: () {}),
      _ToolItem(icon: Icons.tune, label: 'Perspective', onTap: () {}),
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: tools
          .map(
            (tool) => SizedBox(
              width: (MediaQuery.of(context).size.width - 48) / 3,
              child: _buildToolItem(context, tool),
            ),
          )
          .toList(),
    );
  }

  Widget _buildToolItem(BuildContext context, _ToolItem item) {
    return GestureDetector(
      onTap: item.onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: AppPalette.surfaceHigher,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(item.icon, color: AppPalette.textSecondary, size: 24),
            const SizedBox(height: 4),
            Text(
              item.label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppPalette.textHint,
                    fontSize: 10,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToolItem {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  _ToolItem({required this.icon, required this.label, required this.onTap});
}

class TrimPanel extends ConsumerWidget {
  const TrimPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Trim',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 16),
          _buildTrimControls(context, ref),
        ],
      ),
    );
  }

  Widget _buildTrimControls(BuildContext context, WidgetRef ref) {
    final editorState = ref.watch(editorStateProvider);
    final clip = editorState.getSelectedClip();

    if (clip == null) {
      return Text(
        'Select a clip to trim',
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppPalette.textHint,
            ),
      );
    }

    return Column(
      children: [
        _buildTrimButton(context, Icons.content_cut, 'Split', () {
          ref.read(editorStateProvider.notifier).splitClip(
                clip.id,
                editorState.playbackPosition,
              );
        }),
        const SizedBox(height: 8),
        _buildTrimButton(context, Icons.content_copy, 'Duplicate', () {
          ref.read(editorStateProvider.notifier).duplicateClip(clip.id);
        }),
        const SizedBox(height: 8),
        _buildTrimButton(context, Icons.delete_outline, 'Delete', () {
          ref.read(editorStateProvider.notifier).deleteClip(clip.id);
        }),
      ],
    );
  }

  Widget _buildTrimButton(
      BuildContext context, IconData icon, String label, VoidCallback onTap) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 20),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppPalette.textPrimary,
          side: const BorderSide(color: AppPalette.divider),
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }
}

class ColorAdjustmentPanel extends ConsumerWidget {
  const ColorAdjustmentPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Color Adjustment',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 16),
          _buildSliderControl(context, 'Brightness', 0.0, -100, 100, 0),
          _buildSliderControl(context, 'Contrast', 1.0, 0.0, 2.0, 1.0),
          _buildSliderControl(context, 'Saturation', 1.0, 0.0, 2.0, 1.0),
          _buildSliderControl(context, 'Temperature', 0.0, -100, 100, 0),
          _buildSliderControl(context, 'Highlights', 0.0, -100, 100, 0),
          _buildSliderControl(context, 'Shadows', 0.0, -100, 100, 0),
          const SizedBox(height: 16),
          Text(
            'Preset Filters',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: AppPalette.textSecondary,
                ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: FilterModel.getPresetFilters().map((filter) {
              return _FilterChip(filter: filter);
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildSliderControl(BuildContext context, String label, double value,
      double min, double max, double defaultValue) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppPalette.textSecondary,
                  ),
            ),
          ),
          Expanded(
            child: Slider(
              value: value,
              min: min,
              max: max,
              onChanged: (_) {},
              activeColor: AppPalette.primary,
            ),
          ),
          SizedBox(
            width: 45,
            child: Text(
              value.toStringAsFixed(2),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppPalette.textHint,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final FilterModel filter;

  const _FilterChip({required this.filter});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {},
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: filter.id == 'none'
              ? AppPalette.primary
              : AppPalette.surfaceHigher,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color:
                filter.id == 'none' ? AppPalette.primary : AppPalette.divider,
          ),
        ),
        child: Text(
          filter.name,
          style: TextStyle(
            color:
                filter.id == 'none' ? Colors.white : AppPalette.textSecondary,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}
