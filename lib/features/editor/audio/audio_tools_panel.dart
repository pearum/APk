import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_palette.dart';

class AudioToolsPanel extends ConsumerWidget {
  const AudioToolsPanel({super.key});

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
            'Audio',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 16),
          _buildSectionHeader(context, 'Add Audio'),
          _buildAddAudioGrid(context),
          const SizedBox(height: 16),
          _buildSectionHeader(context, 'Volume'),
          _buildVolumeControls(context, ref),
          const SizedBox(height: 16),
          _buildSectionHeader(context, 'Effects'),
          _buildEffectsGrid(context),
          const SizedBox(height: 16),
          _buildSectionHeader(context, 'Waveform'),
          const WaveformDisplay(),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: AppPalette.textSecondary,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }

  Widget _buildAddAudioGrid(BuildContext context) {
    final audioOptions = [
      _AudioOption(icon: Icons.audiotrack, label: 'Background Music'),
      _AudioOption(icon: Icons.voice_chat, label: 'Voiceover'),
      _AudioOption(icon: Icons.library_music, label: 'Sound Effects'),
      _AudioOption(icon: Icons.mic, label: 'Extract Audio'),
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: audioOptions.map((opt) {
        return SizedBox(
          width: (MediaQuery.of(context).size.width - 40) / 2,
          child: _buildAudioOption(context, opt),
        );
      }).toList(),
    );
  }

  Widget _buildAudioOption(BuildContext context, _AudioOption option) {
    return GestureDetector(
      onTap: () {},
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppPalette.surfaceHigher,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(option.icon, color: AppPalette.primary, size: 28),
            const SizedBox(height: 8),
            Text(
              option.label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppPalette.textSecondary,
                  ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVolumeControls(BuildContext context, WidgetRef ref) {
    return Column(
      children: [
        _buildVolumeSlider(context, 'Master Volume', 1.0),
        const SizedBox(height: 8),
        _buildVolumeSlider(context, 'Original Audio', 1.0),
        const SizedBox(height: 8),
        _buildVolumeSlider(context, 'Background Music', 0.8),
      ],
    );
  }

  Widget _buildVolumeSlider(BuildContext context, String label, double value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 120,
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
              min: 0,
              max: 1,
              onChanged: (_) {},
              activeColor: AppPalette.success,
            ),
          ),
          SizedBox(
            width: 40,
            child: Text(
              '${(value * 100).round()}%',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppPalette.textHint,
                  ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEffectsGrid(BuildContext context) {
    final effects = [
      _EffectIcon(icon: Icons.remove_circle_outline, label: 'Fade In'),
      _EffectIcon(icon: Icons.remove_circle_outline, label: 'Fade Out'),
      _EffectIcon(icon: Icons.replay, label: 'Echo'),
      _EffectIcon(icon: Icons.ring_volume, label: 'Reverb'),
      _EffectIcon(icon: Icons.volume_up, label: 'Amplify'),
      _EffectIcon(icon: Icons.volume_off, label: 'Mute'),
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: effects.map((effect) {
        return SizedBox(
          width: (MediaQuery.of(context).size.width - 40) / 3,
          child: _buildEffectChip(context, effect),
        );
      }).toList(),
    );
  }

  Widget _buildEffectChip(BuildContext context, _EffectIcon effect) {
    return GestureDetector(
      onTap: () {},
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: AppPalette.surfaceHigher,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(effect.icon, color: AppPalette.info, size: 22),
            const SizedBox(height: 4),
            Text(
              effect.label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppPalette.textHint,
                    fontSize: 9,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class WaveformDisplay extends StatelessWidget {
  const WaveformDisplay({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: AppPalette.surfaceHigher,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: List.generate(80, (index) {
          final height =
              (0.1 + (index % 10) * 0.15 + (index % 3) * 0.1).clamp(0.1, 0.9);
          final isActive = index > 30 && index < 50;
          return Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 0.5),
              decoration: BoxDecoration(
                color: isActive
                    ? AppPalette.primary.withValues(alpha: 0.7)
                    : AppPalette.primary.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(1),
              ),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: FractionallySizedBox(
                  heightFactor: height,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppPalette.primary.withValues(alpha: 1.0),
                      borderRadius: BorderRadius.circular(1),
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _AudioOption {
  final IconData icon;
  final String label;

  _AudioOption({required this.icon, required this.label});
}

class _EffectIcon {
  final IconData icon;
  final String label;

  _EffectIcon({required this.icon, required this.label});
}
