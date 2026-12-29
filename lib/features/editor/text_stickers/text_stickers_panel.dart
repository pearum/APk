import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/text_layer_model.dart';
import '../../../core/models/sticker_model.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_palette.dart';
import '../editor_state.dart';

class TextEditorPanel extends ConsumerWidget {
  const TextEditorPanel({super.key});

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
            'Text',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 16),
          _buildAddTextButton(context),
          const SizedBox(height: 16),
          Text(
            'Font',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: AppPalette.textSecondary,
                ),
          ),
          const SizedBox(height: 8),
          _buildFontGrid(context),
          const SizedBox(height: 16),
          Text(
            'Animation',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: AppPalette.textSecondary,
                ),
          ),
          const SizedBox(height: 8),
          _buildAnimationGrid(context),
        ],
      ),
    );
  }

  Widget _buildAddTextButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () {
          // Add new text layer
        },
        icon: const Icon(Icons.add, size: 20),
        label: const Text('Add Text'),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppPalette.primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  Widget _buildFontGrid(BuildContext context) {
    final fonts = [
      'Inter',
      'SpaceGrotesk',
      'Playfair Display',
      'Roboto',
      'Montserrat',
      'Lora',
      'Oswald',
      'Poppins'
    ];
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: fonts.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 2,
      ),
      itemBuilder: (context, index) {
        final font = fonts[index];
        return GestureDetector(
          onTap: () {},
          child: Container(
            decoration: BoxDecoration(
              color: AppPalette.surfaceHigher,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                font,
                style: TextStyle(
                  fontFamily: font,
                  color: Colors.white,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAnimationGrid(BuildContext context) {
    final animations = [
      _AnimType(icon: Icons.do_not_disturb_on, label: 'None'),
      _AnimType(icon: Icons.format_underlined, label: 'Fade'),
      _AnimType(icon: Icons.exposure_plus_1, label: 'Pop'),
      _AnimType(icon: Icons.type_specimen, label: 'Typewriter'),
      _AnimType(icon: Icons.arrow_upward, label: 'Slide Up'),
      _AnimType(icon: Icons.zoom_in, label: 'Zoom In'),
      _AnimType(icon: Icons.golf_course, label: 'Bounce'),
      _AnimType(icon: Icons.waving_hand, label: 'Wobble'),
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: animations.map((anim) {
        return SizedBox(
          width: (MediaQuery.of(context).size.width - 56) / 4,
          child: _buildAnimChip(context, anim),
        );
      }).toList(),
    );
  }

  Widget _buildAnimChip(BuildContext context, _AnimType anim) {
    return GestureDetector(
      onTap: () {},
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: AppPalette.surfaceHigher,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(anim.icon, color: AppPalette.textSecondary, size: 20),
            const SizedBox(height: 2),
            Text(
              anim.label,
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

class _AnimType {
  final IconData icon;
  final String label;

  _AnimType({required this.icon, required this.label});
}

class StickersPanel extends ConsumerWidget {
  const StickersPanel({super.key});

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
            'Stickers',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 16),
          _buildCategoryTabs(context),
          const SizedBox(height: 16),
          Expanded(
            child: _buildStickerGrid(context),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryTabs(BuildContext context) {
    final categories = ['Emoji', 'Objects', 'Arrows', 'Shapes', 'Icons', 'GIF'];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: categories.map((cat) {
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Text(cat),
              onSelected: (_) {},
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildStickerGrid(BuildContext context) {
    final stickers = List.generate(20, (i) => 'Sticker $i');
    return GridView.builder(
      shrinkWrap: true,
      physics: const BouncingScrollPhysics(),
      itemCount: stickers.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 1,
      ),
      itemBuilder: (context, index) {
        return GestureDetector(
          onTap: () {},
          child: Container(
            decoration: BoxDecoration(
              color: AppPalette.surfaceHigher,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Center(
              child: const Icon(Icons.emoji_emotions,
                  color: AppPalette.textHint, size: 28),
            ),
          ),
        );
      },
    );
  }
}

class TextStyleEditor extends ConsumerWidget {
  const TextStyleEditor({super.key});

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
          Text('Text Style', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 16),
          _buildTextField(context, 'Text', ''),
          _buildColorRow(context, 'Text Color', const Color(0xFFFFFFFF)),
          _buildColorRow(context, 'Background', const Color(0x00000000)),
          _buildSliderRow(context, 'Size', 24, 10, 100, 24),
          _buildToggleRow(context, 'Bold', false),
          _buildToggleRow(context, 'Italic', false),
          const SizedBox(height: 16),
          Text('Alignment',
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(color: AppPalette.textSecondary)),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildAlignButton(Icons.format_align_left, 'Left'),
              _buildAlignButton(Icons.format_align_center, 'Center'),
              _buildAlignButton(Icons.format_align_right, 'Right'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(BuildContext context, String label, String hint) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: TextField(
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          filled: true,
          fillColor: AppPalette.surfaceHigher,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide.none),
        ),
      ),
    );
  }

  Widget _buildColorRow(
      BuildContext context, String label, Color currentColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
              width: 80,
              child: Text(label,
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: AppPalette.textSecondary))),
          const Spacer(),
          Container(
            width: 32,
            height: 32,
            decoration:
                BoxDecoration(color: currentColor, shape: BoxShape.circle),
          ),
        ],
      ),
    );
  }

  Widget _buildSliderRow(BuildContext context, String label, double value,
      double min, double max, double currentValue) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
              width: 80,
              child: Text(label,
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: AppPalette.textSecondary))),
          Expanded(
              child: Slider(
                  value: currentValue, min: min, max: max, onChanged: (_) {})),
          SizedBox(
              width: 40,
              child: Text('$currentValue',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: AppPalette.textHint))),
        ],
      ),
    );
  }

  Widget _buildToggleRow(BuildContext context, String label, bool value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: AppPalette.textSecondary)),
          Container(
            width: 50,
            height: 28,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: value ? AppPalette.primary : AppPalette.surfaceHigher,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAlignButton(IconData icon, String label) {
    return GestureDetector(
      onTap: () {},
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppPalette.surfaceHigher,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppPalette.textSecondary, size: 22),
            const SizedBox(height: 2),
            Text(label,
                style:
                    const TextStyle(color: AppPalette.textHint, fontSize: 9)),
          ],
        ),
      ),
    );
  }
}
