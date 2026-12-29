import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/app_palette.dart';
import '../../core/utils/khmer_text_utils.dart';
import '../../services/storage/app_preferences.dart';
import '../ai/ai_module.dart';
import 'dubbing_state.dart';

/// TrabekPrey Android AI Dubbing screen (Free APIs + Pure Piseth & Sreymom).
class DubbingScreen extends ConsumerStatefulWidget {
  const DubbingScreen({super.key});

  @override
  ConsumerState<DubbingScreen> createState() => _DubbingScreenState();
}

class _DubbingScreenState extends ConsumerState<DubbingScreen> {
  final ImagePicker _imagePicker = ImagePicker();
  final TextEditingController _notesController = TextEditingController();
  VideoPlayerController? _videoController;
  bool _isImporting = false;

  @override
  void dispose() {
    _videoController?.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _importMedia() async {
    if (_isImporting) return;
    setState(() => _isImporting = true);

    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppPalette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading:
                  const Icon(Icons.video_library, color: AppPalette.primary),
              title: const Text('Import Video from Gallery'),
              onTap: () => Navigator.pop(context, 'gallery_video'),
            ),
            ListTile(
              leading: const Icon(Icons.videocam, color: AppPalette.primary),
              title: const Text('Record Video'),
              onTap: () => Navigator.pop(context, 'video'),
            ),
          ],
        ),
      ),
    );

    if (choice == null) {
      setState(() => _isImporting = false);
      return;
    }

    final XFile? media = choice == 'video'
        ? await _imagePicker.pickVideo(source: ImageSource.camera)
        : await _imagePicker.pickVideo(source: ImageSource.gallery);

    if (media == null || media.path.isEmpty) {
      setState(() => _isImporting = false);
      return;
    }

    await _initializeVideoPlayer(media.path);
    if (mounted) setState(() => _isImporting = false);
  }

  Future<void> _initializeVideoPlayer(String videoPath) async {
    await _videoController?.dispose();
    _videoController = VideoPlayerController.file(File(videoPath));
    try {
      await _videoController!.initialize();
      _videoController!.addListener(() {
        if (mounted) setState(() {});
      });
      if (!mounted) return;
      final duration =
          _videoController!.value.duration.inMilliseconds / 1000.0;
      ref.read(dubbingProvider.notifier).setVideo(videoPath, duration);
      setState(() {});
      _videoController!.play();
    } catch (e) {
      if (mounted) {
        ref.read(dubbingProvider.notifier).setVideo(videoPath, 12.0);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load video: $e')),
        );
      }
    }
  }

  void _togglePlayPause() {
    final controller = _videoController;
    if (controller == null || !controller.value.isInitialized) return;
    if (controller.value.isPlaying) {
      controller.pause();
    } else {
      controller.play();
    }
  }

  void _seekToFraction(double fraction) {
    final controller = _videoController;
    if (controller == null || !controller.value.isInitialized) return;
    final total = controller.value.duration.inMilliseconds;
    controller.seekTo(Duration(milliseconds: (total * fraction).round()));
  }

  void _playSegment(TranscriptSegment segment) {
    final controller = _videoController;
    if (controller == null || !controller.value.isInitialized) return;
    controller.seekTo(
      Duration(milliseconds: (segment.startTime * 1000).round()),
    );
    controller.play();
  }

  Future<void> _previewSyncedDub(DubbingState dubbing) async {
    final notifier = ref.read(dubbingProvider.notifier);
    if (dubbing.isPreviewPlaying) {
      _videoController?.pause();
      await notifier.stopPreview();
      return;
    }
    if (_videoController != null && _videoController!.value.isInitialized) {
      await _videoController!.setVolume(
        dubbing.isOriginalAudioMuted ? 0.0 : dubbing.originalAudioVolume,
      );
      await _videoController!.seekTo(Duration.zero);
      await _videoController!.play();
    }
    await notifier.previewDubbing();
  }

  Future<void> _exportAndNotify() async {
    final path = await ref.read(dubbingProvider.notifier).exportDubbedVideo();
    if (path != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('🎉 Export MP4 រួចរាល់! រក្សាទុកក្នុង Movies/TrabekPreyDub'),
          backgroundColor: AppPalette.success,
        ),
      );
    }
  }

  Future<void> _shareFile(String path, String text) async {
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(path)],
          text: text,
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Share failed: $e')),
        );
      }
    }
  }

  Future<void> _shareSrt() async {
    try {
      final path = await ref.read(dubbingProvider.notifier).exportSrtFile();
      await _shareFile(path, 'TrabekPrey Khmer Dubbing SRT');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('SRT export failed: $e')),
        );
      }
    }
  }

  Future<void> _editLineDialog({
    required int index,
    required String initialText,
    required String title,
    required void Function(String value) onSave,
  }) async {
    final textController = TextEditingController(text: initialText);
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppPalette.surfaceHigher,
        title: Text(title),
        content: TextField(
          controller: textController,
          autofocus: true,
          minLines: 2,
          maxLines: 5,
          style: const TextStyle(color: AppPalette.textPrimary),
          decoration: InputDecoration(
            filled: true,
            fillColor: AppPalette.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, textController.text),
            style: FilledButton.styleFrom(
              backgroundColor: AppPalette.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    textController.dispose();
    if (result != null && result.trim().isNotEmpty) {
      onSave(result.trim());
    }
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString();
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final dubbing = ref.watch(dubbingProvider);

    return Scaffold(
      backgroundColor: AppPalette.background,
      appBar: AppBar(
        title: const Text('TrabekPrey AI Dub'),
        actions: [
          IconButton(
            icon: const Icon(Icons.key),
            tooltip: 'Free AI Settings (Groq / Gemini)',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AISettingsScreen()),
            ),
          ),
          IconButton(
            icon: _isImporting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.add_photo_alternate),
            onPressed: _isImporting ? null : _importMedia,
            tooltip: 'Import Video',
          ),
        ],
      ),
      body: !dubbing.hasVideo
          ? _buildImportHero()
          : SafeArea(
              child: Column(
                children: [
                  _buildVideoSection(dubbing),
                  Expanded(child: _buildWorkArea(dubbing)),
                ],
              ),
            ),
    );
  }

  Widget _buildImportHero() {
    final hasAnyKey = AppPreferences.instance.hasAnySttKey;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                gradient: AppPalette.primaryGradient,
                borderRadius: BorderRadius.circular(32),
              ),
              child: const Icon(
                Icons.record_voice_over,
                color: Colors.white,
                size: 52,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'បញ្ចូលវីដេអូដើម្បីបញ្ចូលសម្លេងខ្មែរ',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppPalette.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Free APIs Only (Groq Whisper + Gemini Free + Google Free)\n'
              'សម្លេង AI ខ្មែរ: ពិសិដ្ឋ (Piseth) & ស្រីមុំ (Sreymom)',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppPalette.textSecondary, fontSize: 13.5),
            ),
            const SizedBox(height: 28),
            FilledButton.icon(
              onPressed: _isImporting ? null : _importMedia,
              icon: const Icon(Icons.add_photo_alternate),
              label: const Text('Import Video'),
              style: FilledButton.styleFrom(
                backgroundColor: AppPalette.primary,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            if (!hasAnyKey) ...[
              const SizedBox(height: 14),
              TextButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AISettingsScreen()),
                ),
                icon: const Icon(Icons.key, size: 18),
                label: const Text('ដាក់ Free API Key (Groq / Gemini)'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildVideoSection(DubbingState dubbing) {
    final controller = _videoController;
    final initialized = controller?.value.isInitialized ?? false;
    final position = initialized ? controller!.value.position : Duration.zero;
    final total = initialized
        ? controller!.value.duration
        : Duration(milliseconds: (dubbing.videoDuration * 1000).round());
    final progress = total.inMilliseconds > 0
        ? position.inMilliseconds / total.inMilliseconds
        : 0.0;

    return Container(
      color: AppPalette.surface,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Container(
              color: Colors.black,
              width: double.infinity,
              height: 180,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (!initialized)
                    const Center(
                      child:
                          CircularProgressIndicator(color: AppPalette.primary),
                    )
                  else
                    AspectRatio(
                      aspectRatio: controller!.value.aspectRatio,
                      child: VideoPlayer(controller),
                    ),
                  GestureDetector(
                    onTap: _togglePlayPause,
                    child: Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.45),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppPalette.primary.withValues(alpha: 0.6),
                          width: 1.5,
                        ),
                      ),
                      child: Icon(
                        initialized && controller!.value.isPlaying
                            ? Icons.pause
                            : Icons.play_arrow,
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                _fmt(position),
                style: const TextStyle(
                  color: AppPalette.textPrimary,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    void seek(double dx) {
                      if (constraints.maxWidth <= 0) return;
                      _seekToFraction((dx / constraints.maxWidth).clamp(0.0, 1.0));
                    }

                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapUp: (d) => seek(d.localPosition.dx),
                      onHorizontalDragUpdate: (d) => seek(d.localPosition.dx),
                      child: Container(
                        height: 20,
                        alignment: Alignment.center,
                        child: Stack(
                          alignment: Alignment.centerLeft,
                          children: [
                            Container(
                              height: 5,
                              decoration: BoxDecoration(
                                color: AppPalette.surfaceHigher,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                            FractionallySizedBox(
                              widthFactor: progress.clamp(0.0, 1.0),
                              child: Container(
                                height: 5,
                                decoration: BoxDecoration(
                                  gradient: AppPalette.primaryGradient,
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 10),
              Text(
                _fmt(total),
                style: const TextStyle(
                  color: AppPalette.textHint,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWorkArea(DubbingState dubbing) {
    return Column(
      children: [
        _buildTabBar(dubbing),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: _buildTabContent(dubbing),
            ),
          ),
        ),
        if (dubbing.isProcessing ||
            dubbing.statusMessage.isNotEmpty ||
            dubbing.error != null)
          _buildStatusCard(dubbing),
        _buildActionBar(dubbing),
      ],
    );
  }

  static const Map<DubbingTab, (IconData, String)> _tabs = {
    DubbingTab.transcript: (Icons.notes, 'Transcript'),
    DubbingTab.translation: (Icons.translate, 'Khmer'),
    DubbingTab.voice: (Icons.record_voice_over, 'Voice'),
    DubbingTab.notes: (Icons.edit_note, 'Notes'),
  };

  Widget _buildTabBar(DubbingState dubbing) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: DubbingTab.values.map((tab) {
          final selected = dubbing.activeTab == tab;
          final meta = _tabs[tab]!;
          return Expanded(
            child: GestureDetector(
              onTap: () => ref.read(dubbingProvider.notifier).setActiveTab(tab),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  color: selected
                      ? AppPalette.primary.withValues(alpha: 0.22)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      meta.$1,
                      size: 16,
                      color: selected ? AppPalette.primary : AppPalette.textHint,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        meta.$2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: selected
                              ? AppPalette.textPrimary
                              : AppPalette.textHint,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildTabContent(DubbingState dubbing) {
    switch (dubbing.activeTab) {
      case DubbingTab.transcript:
        return _buildTranscriptTab(dubbing);
      case DubbingTab.translation:
        return _buildTranslationTab(dubbing);
      case DubbingTab.voice:
        return _buildVoiceTab(dubbing);
      case DubbingTab.notes:
        return _buildNotesTab(dubbing);
    }
  }

  Widget _buildSpeakerChip(int index, TranscriptSegment segment) {
    final isMale = KhmerTextUtils.isMaleVoice(segment.voiceId);
    final color = isMale ? const Color(0xFF4BA3FF) : const Color(0xFFFF6BA8);
    final label = isMale ? 'ពិសិដ្ឋ' : 'ស្រីមុំ';
    return GestureDetector(
      onTap: () => ref.read(dubbingProvider.notifier).toggleSegmentVoice(index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.55)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isMale ? Icons.male : Icons.female,
              size: 13,
              color: color,
            ),
            const SizedBox(width: 3),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTranscriptTab(DubbingState dubbing) {
    if (!dubbing.hasTranscript) {
      return const Center(
        child: Text(
          'មិនទាន់មានអត្ថបទទេ\nចុច Transcribe ដើម្បីទាញយកការសន្ទនា និងបកប្រែខ្មែរ។',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppPalette.textHint, fontSize: 13),
        ),
      );
    }
    return ListView.separated(
      key: const ValueKey('transcript'),
      itemCount: dubbing.segments.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final seg = dubbing.segments[index];
        final startFmt =
            _fmt(Duration(milliseconds: (seg.startTime * 1000).round()));
        final endFmt =
            _fmt(Duration(milliseconds: (seg.endTime * 1000).round()));
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppPalette.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppPalette.divider.withValues(alpha: 0.4),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppPalette.primary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '$startFmt → $endFmt',
                      style: const TextStyle(
                        color: AppPalette.primary,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _buildSpeakerChip(index, seg),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                seg.text,
                style: const TextStyle(
                  color: AppPalette.textPrimary,
                  fontSize: 13.5,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _actionChip(
                    icon: Icons.play_arrow,
                    label: 'Play',
                    color: AppPalette.secondary,
                    onTap: () => _playSegment(seg),
                  ),
                  const SizedBox(width: 8),
                  _actionChip(
                    icon: Icons.edit_outlined,
                    label: 'Edit',
                    color: AppPalette.primary,
                    onTap: () => _editLineDialog(
                      index: index,
                      initialText: seg.text,
                      title: 'Edit transcript',
                      onSave: (val) => ref
                          .read(dubbingProvider.notifier)
                          .updateSegmentText(index, val),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTranslationTab(DubbingState dubbing) {
    if (!dubbing.hasTranscript) {
      return const Center(
        child: Text(
          'សូមចុច Transcribe ជាមុនសិន\nទើបអាចកែសម្រួល និងបកប្រែភាសាខ្មែរបាន។',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppPalette.textHint, fontSize: 13),
        ),
      );
    }
    final notifier = ref.read(dubbingProvider.notifier);
    return Column(
      key: const ValueKey('translation'),
      children: [
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: AppPalette.surface,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: dubbing.targetLanguage,
                    isExpanded: true,
                    dropdownColor: AppPalette.surfaceHigher,
                    items: const [
                      'Khmer', 'English', 'Spanish', 'French', 'Japanese', 'Arabic',
                    ]
                        .map(
                          (lang) => DropdownMenuItem(
                            value: lang,
                            child: Text(
                              lang,
                              style: const TextStyle(
                                color: AppPalette.textPrimary,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: dubbing.isProcessing
                        ? null
                        : (lang) {
                            if (lang != null) {
                              notifier.translateTranscript(lang);
                            }
                          },
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.tonalIcon(
              onPressed: dubbing.isProcessing ? null : _shareSrt,
              icon: const Icon(Icons.subtitles, size: 17),
              label: const Text('SRT'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(
          child: ListView.separated(
            itemCount: dubbing.segments.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final seg = dubbing.segments[index];
              final translated = seg.translation ?? '';
              return Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppPalette.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppPalette.divider.withValues(alpha: 0.4),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _buildSpeakerChip(index, seg),
                        const Spacer(),
                        _actionChip(
                          icon: Icons.volume_up,
                          label: 'Listen',
                          color: AppPalette.secondary,
                          onTap: () => notifier.playSingleCuePreview(seg),
                        ),
                        const SizedBox(width: 6),
                        _actionChip(
                          icon: Icons.edit,
                          label: 'Edit',
                          color: AppPalette.primary,
                          onTap: () => _editLineDialog(
                            index: index,
                            initialText: translated,
                            title: 'កែប្រែពាក្យខ្មែរ',
                            onSave: (val) =>
                                notifier.updateSegmentTranslation(index, val),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      translated.isEmpty ? '— មិនទាន់បកប្រែ —' : translated,
                      style: TextStyle(
                        color: translated.isEmpty
                            ? AppPalette.textHint
                            : AppPalette.textPrimary,
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      seg.text,
                      style: const TextStyle(
                        color: AppPalette.textHint,
                        fontSize: 11.5,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildVoiceTab(DubbingState dubbing) {
    final notifier = ref.read(dubbingProvider.notifier);
    const modes = [
      ('auto', 'Auto (ពិសិដ្ឋ + ស្រីមុំ)'),
      ('male', 'ពិសិដ្ឋ (Piseth)'),
      ('female', 'ស្រីមុំ (Sreymom)'),
    ];

    return ListView(
      key: const ValueKey('voice'),
      children: [
        const Text(
          'ជ្រើសរើសសម្លេង AI ខ្មែរ (+0Hz Natural)',
          style: TextStyle(
            color: AppPalette.textSecondary,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: modes.map((m) {
            final selected = dubbing.voiceMode == m.$1;
            return GestureDetector(
              onTap: dubbing.isProcessing
                  ? null
                  : () => notifier.setVoiceMode(m.$1),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                decoration: BoxDecoration(
                  color: selected
                      ? AppPalette.primary.withValues(alpha: 0.22)
                      : AppPalette.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: selected
                        ? AppPalette.primary
                        : AppPalette.divider.withValues(alpha: 0.5),
                  ),
                ),
                child: Text(
                  m.$2,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: selected
                        ? AppPalette.textPrimary
                        : AppPalette.textSecondary,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppPalette.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppPalette.divider.withValues(alpha: 0.4),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'កម្រិតសម្លេងខ្មែរ (Voice Volume): ${(dubbing.voiceVolume * 100).round()}%',
                style: const TextStyle(
                  color: AppPalette.textSecondary,
                  fontSize: 12,
                ),
              ),
              Slider(
                value: dubbing.voiceVolume,
                min: 0.4,
                max: 1.5,
                divisions: 11,
                activeColor: AppPalette.primary,
                onChanged: (v) => notifier.setVoiceVolume(v),
              ),
              Row(
                children: [
                  Icon(
                    dubbing.isOriginalAudioMuted
                        ? Icons.volume_off
                        : Icons.music_note,
                    color: AppPalette.textPrimary,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      dubbing.isOriginalAudioMuted
                          ? 'បិទសម្លេងដើម (Pure Khmer)'
                          : 'សម្លេងដើម/ភ្លេង: ${(dubbing.originalAudioVolume * 100).round()}%',
                      style: const TextStyle(
                        color: AppPalette.textPrimary,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  Switch(
                    value: dubbing.isOriginalAudioMuted,
                    onChanged: (v) => notifier.setOriginalAudioMuted(v),
                    activeColor: AppPalette.primary,
                  ),
                ],
              ),
              Slider(
                value: dubbing.originalAudioVolume,
                min: 0.0,
                max: 1.0,
                divisions: 20,
                activeColor: AppPalette.secondary,
                onChanged: dubbing.isOriginalAudioMuted
                    ? null
                    : (v) => notifier.setOriginalAudioVolume(v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppPalette.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: (dubbing.isVoiceReady
                      ? AppPalette.success
                      : AppPalette.divider)
                  .withValues(alpha: 0.5),
            ),
          ),
          child: Row(
            children: [
              Icon(
                dubbing.isVoiceReady ? Icons.check_circle : Icons.graphic_eq,
                color: dubbing.isVoiceReady
                    ? AppPalette.success
                    : AppPalette.textHint,
                size: 26,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dubbing.isVoiceReady
                          ? 'សម្លេង ពិសិដ្ឋ/ស្រីមុំ រួចរាល់!'
                          : 'មិនទាន់មានសម្លេង AI ទេ',
                      style: const TextStyle(
                        color: AppPalette.textPrimary,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Text(
                      'Edge-TTS Neural (km-KH-PisethNeural & km-KH-SreymomNeural)',
                      style: TextStyle(
                        color: AppPalette.textHint,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (dubbing.isVoiceReady) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: dubbing.isProcessing
                      ? null
                      : () => _previewSyncedDub(dubbing),
                  icon: Icon(
                    dubbing.isPreviewPlaying ? Icons.stop : Icons.play_arrow,
                  ),
                  label: Text(
                    dubbing.isPreviewPlaying ? 'Stop' : 'Preview',
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppPalette.secondary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: dubbing.isProcessing ? null : _exportAndNotify,
                  icon: const Icon(Icons.movie_creation),
                  label: const Text('Export MP4'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppPalette.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                ),
              ),
            ],
          ),
        ],
        if (dubbing.exportedVideoPath != null) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _shareFile(
                    dubbing.exportedVideoPath!,
                    'Dubbed in Khmer with ${AppConstants.appName}',
                  ),
                  icon: const Icon(Icons.share),
                  label: const Text('Share MP4'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _shareSrt,
                  icon: const Icon(Icons.subtitles),
                  label: const Text('Share SRT'),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildNotesTab(DubbingState dubbing) {
    if (_notesController.text != dubbing.notes) {
      _notesController.value = _notesController.value.copyWith(
        text: dubbing.notes,
        selection: TextSelection.collapsed(offset: dubbing.notes.length),
      );
    }
    return TextField(
      key: const ValueKey('notes'),
      controller: _notesController,
      maxLines: null,
      expands: true,
      textAlignVertical: TextAlignVertical.top,
      style: const TextStyle(
        color: AppPalette.textPrimary,
        fontSize: 13.5,
        height: 1.5,
      ),
      decoration: InputDecoration(
        hintText: 'កំណត់ចំណាំសាច់រឿង / តួអង្គ...',
        hintStyle: const TextStyle(color: AppPalette.textHint, fontSize: 13),
        filled: true,
        fillColor: AppPalette.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: AppPalette.divider.withValues(alpha: 0.4),
          ),
        ),
        contentPadding: const EdgeInsets.all(14),
      ),
      onChanged: (value) =>
          ref.read(dubbingProvider.notifier).updateNotes(value),
    );
  }

  Widget _buildStatusCard(DubbingState dubbing) {
    final running = dubbing.isProcessing;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: dubbing.error != null
              ? AppPalette.error.withValues(alpha: 0.5)
              : AppPalette.divider.withValues(alpha: 0.4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (dubbing.error != null)
            Row(
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 16,
                  color: AppPalette.error,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    dubbing.error!,
                    style: const TextStyle(
                      color: AppPalette.error,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          if (running) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: dubbing.progress.clamp(0.0, 1.0),
                minHeight: 6,
                backgroundColor: AppPalette.surfaceHigher,
                valueColor: const AlwaysStoppedAnimation(AppPalette.primary),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    dubbing.statusMessage,
                    style: const TextStyle(
                      color: AppPalette.textSecondary,
                      fontSize: 11.5,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () => ref.read(dubbingProvider.notifier).stopProcess(),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppPalette.error.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Stop',
                      style: TextStyle(
                        color: AppPalette.error,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ] else if (dubbing.statusMessage.isNotEmpty) ...[
            Text(
              dubbing.statusMessage,
              style: const TextStyle(
                color: AppPalette.textSecondary,
                fontSize: 11.5,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActionBar(DubbingState dubbing) {
    final notifier = ref.read(dubbingProvider.notifier);
    final prefs = AppPreferences.instance;
    final hasAnyKey = prefs.hasAnySttKey;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: _bigButton(
              label: dubbing.isProcessing &&
                      dubbing.activeJob == DubbingJob.transcribe
                  ? 'Working…'
                  : 'Transcribe',
              subLabel: hasAnyKey
                  ? 'Free AI STT + Khmer Translation'
                  : 'សូមដាក់ Free Key ក្នុង 🔑 Settings',
              icon: Icons.graphic_eq,
              gradient: AppPalette.primaryGradient,
              enabled: dubbing.canTranscribe,
              onTap: notifier.startTranscription,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: _bigButton(
              label: dubbing.isVoiceReady ? 'Voice Ready' : 'AI Voice',
              subLabel: 'ពិសិដ្ឋ & ស្រីមុំ',
              icon: Icons.record_voice_over,
              gradient: const LinearGradient(
                colors: [
                  AppPalette.surfaceElevated,
                  AppPalette.surfaceElevated,
                ],
              ),
              enabled: dubbing.canGenerateVoice,
              onTap: notifier.generateVoice,
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionChip({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.45)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 13),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bigButton({
    required String label,
    required String subLabel,
    required IconData icon,
    required Gradient gradient,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return Opacity(
      opacity: enabled ? 1.0 : 0.45,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(14),
          child: Ink(
            decoration: BoxDecoration(
              gradient: gradient,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: Colors.white, size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          label,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          subLabel,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.78),
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
