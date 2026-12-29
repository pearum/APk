import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/models/project_model.dart';
import '../../core/models/export_settings_model.dart';
import '../../services/ffmpeg/ffmpeg_service.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_palette.dart';
import '../../features/editor/editor_state.dart';

class ExportPanel extends ConsumerStatefulWidget {
  const ExportPanel({super.key});

  @override
  ConsumerState<ExportPanel> createState() => _ExportPanelState();
}

class _ExportPanelState extends ConsumerState<ExportPanel> {
  bool _isExporting = false;
  double _exportProgress = 0;
  String _exportStatus = '';

  @override
  Widget build(BuildContext context) {
    final editorState = ref.watch(editorStateProvider);
    final project = editorState.project;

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
            'Export',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 16),
          // Resolution settings
          _buildResolutionSection(context),
          const SizedBox(height: 16),
          // Quality settings
          _buildQualitySection(context),
          const SizedBox(height: 16),
          // Audio settings
          _buildAudioSection(context),
          const SizedBox(height: 24),
          // Export button
          _buildExportButton(context, project),
          if (_isExporting) ...[
            const SizedBox(height: 16),
            _buildProgressIndicator(),
            const SizedBox(height: 8),
            Text(
              _exportStatus,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppPalette.textHint,
                  ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildResolutionSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Resolution',
            style: Theme.of(context)
                .textTheme
                .titleSmall
                ?.copyWith(color: AppPalette.textSecondary)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _buildResolutionChip('1080p', 1080, 1920, true),
            _buildResolutionChip('720p', 720, 1280, false),
            _buildResolutionChip('4K', 2160, 3840, false),
            _buildResolutionChip('480p', 480, 858, false),
          ],
        ),
      ],
    );
  }

  Widget _buildResolutionChip(
      String label, int height, int width, bool isSelected) {
    return GestureDetector(
      onTap: () {},
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppPalette.primary : AppPalette.surfaceHigher,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? AppPalette.primary : Colors.transparent,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : AppPalette.textSecondary,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }

  Widget _buildQualitySection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Quality',
            style: Theme.of(context)
                .textTheme
                .titleSmall
                ?.copyWith(color: AppPalette.textSecondary)),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _buildQualityOption(context, 'High', true),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildQualityOption(context, 'Medium', false),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildQualityOption(context, 'Low', false),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQualityOption(
      BuildContext context, String label, bool isSelected) {
    return GestureDetector(
      onTap: () {},
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppPalette.primary : AppPalette.surfaceHigher,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : AppPalette.textSecondary,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAudioSection(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text('Include Audio',
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: AppPalette.textSecondary)),
        GestureDetector(
          onTap: () {},
          child: Container(
            width: 50,
            height: 28,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: AppPalette.primary,
            ),
            child: Align(
              alignment: Alignment.centerRight,
              child: Container(
                  width: 24,
                  height: 24,
                  decoration: const BoxDecoration(
                      shape: BoxShape.circle, color: Colors.white)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildExportButton(BuildContext context, ProjectModel project) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _isExporting ? null : () => _startExport(context, project),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppPalette.primary,
          foregroundColor: Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 0,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.download_rounded, size: 22),
            const SizedBox(width: 8),
            Text(
              _isExporting ? 'Exporting...' : 'Export Video',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _startExport(BuildContext context, ProjectModel project) async {
    setState(() {
      _isExporting = true;
      _exportProgress = 0;
      _exportStatus = 'Preparing export...';
    });

    try {
      // Simulate progress (replace with actual FFmpeg)
      for (int i = 0; i <= 100; i += 5) {
        await Future.delayed(const Duration(milliseconds: 200));
        setState(() {
          _exportProgress = i / 100;
          _exportStatus = 'Exporting... $i%';
        });
      }

      setState(() {
        _exportStatus = 'Export complete!';
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Export completed!'),
            backgroundColor: AppPalette.success,
          ),
        );
      }
    } catch (e) {
      setState(() {
        _exportStatus = 'Export failed';
      });
    } finally {
      setState(() {
        _isExporting = false;
      });
    }
  }

  Widget _buildProgressIndicator() {
    return Column(
      children: [
        LinearProgressIndicator(
          value: _exportProgress,
          backgroundColor: AppPalette.surfaceHigher,
          valueColor: const AlwaysStoppedAnimation<Color>(AppPalette.primary),
          minHeight: 8,
        ),
        const SizedBox(height: 4),
        Text(
          '${(_exportProgress * 100).toStringAsFixed(0)}%',
          style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppPalette.primary),
        ),
      ],
    );
  }
}

class ExportSettingsScreen extends StatelessWidget {
  const ExportSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Export Settings')),
      body: const SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: ExportPanel(),
        ),
      ),
    );
  }
}
