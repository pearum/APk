import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_palette.dart';
import '../../core/models/clip_model.dart';
import '../../core/models/track_model.dart';
import '../../core/utils/format_utils.dart';
import '../../services/storage/app_preferences.dart';
import '../../shared/themes/app_theme.dart';
import '../../shared/widgets/app_widgets.dart';
import '../../shared/widgets/control_widgets.dart';
import '../../shared/widgets/project_widgets.dart';
import '../project/project_manager.dart';
import '../ai/ai_module.dart';
import '../dubbing/dubbing_screen.dart';
import '../editor/editor_state.dart';
import '../editor/timeline/timeline_widget.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const DubbingScreen(),
      const ProjectsPage(),
      const SettingsPage(),
    ];

    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: pages[_currentIndex],
      ),
      bottomNavigationBar: Container(
        height: 80,
        decoration: BoxDecoration(
          color: AppPalette.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 20,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildNavItem(Icons.home, 'Home', 0),
            _buildNavItem(Icons.video_library, 'Projects', 1),
            _buildNavItem(Icons.settings, 'Settings', 2),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, int index) {
    final isSelected = _currentIndex == index;
    return GestureDetector(
      onTap: () {
        setState(() => _currentIndex = index);
      },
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

class EditorPage extends ConsumerStatefulWidget {
  const EditorPage({super.key});

  @override
  ConsumerState<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends ConsumerState<EditorPage> {
  final ImagePicker _imagePicker = ImagePicker();
  VideoPlayerController? _videoController;
  bool _isImporting = false;

  @override
  void dispose() {
    _videoController?.dispose();
    super.dispose();
  }

  Future<void> _importMedia() async {
    if (_isImporting) return;
    setState(() => _isImporting = true);

    // Show options to pick video or image
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.videocam),
              title: const Text('Import Video'),
              onTap: () => Navigator.pop(context, 'video'),
            ),
            ListTile(
              leading: const Icon(Icons.photo),
              title: const Text('Import Image'),
              onTap: () => Navigator.pop(context, 'image'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Import from Gallery (Video)'),
              onTap: () => Navigator.pop(context, 'gallery_video'),
            ),
          ],
        ),
      ),
    );

    if (choice == null) {
      setState(() => _isImporting = false);
      return;
    }

    XFile? media;
    if (choice == 'video') {
      media = await _imagePicker.pickVideo(source: ImageSource.camera);
    } else if (choice == 'image') {
      media = await _imagePicker.pickImage(source: ImageSource.camera);
    } else if (choice == 'gallery_video') {
      media = await _imagePicker.pickVideo(source: ImageSource.gallery);
    }

    if (media == null || media.path.isEmpty) {
      setState(() => _isImporting = false);
      return;
    }

    final extension = media.path.split('.').last.toLowerCase();

    ClipType clipType;
    if (['mp4', 'mov', 'mkv', 'avi', 'webm'].contains(extension)) {
      clipType = ClipType.video;
    } else if (['jpg', 'jpeg', 'png', 'gif', 'webp'].contains(extension)) {
      clipType = ClipType.image;
    } else {
      clipType = ClipType.video;
    }

    final clip = ClipModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      assetPath: media.path,
      thumbnailPath: '',
      type: clipType,
      format: _getMediaFormat(extension),
      duration: clipType == ClipType.video ? 10.0 : 0.0,
      startTime: 0,
      endTime: clipType == ClipType.video ? 10.0 : 0.0,
    );

    // Add clip to first video track
    ref.read(editorStateProvider.notifier).addClipToTrack(clip, 0);

    // Update preview if it's a video
    if (clipType == ClipType.video) {
      _initializeVideoPlayer(media.path);
    }

    setState(() => _isImporting = false);
  }

  Future<void> _initializeVideoPlayer(String videoPath) async {
    // Dispose old controller
    await _videoController?.dispose();

    _videoController = VideoPlayerController.file(File(videoPath));
    try {
      await _videoController!.initialize();
      if (mounted) {
        setState(() {});
        // Set preview in editor state
        ref.read(editorStateProvider.notifier).setPreviewVideo(videoPath);
        // Auto-play
        _videoController!.play();
        ref.read(editorStateProvider.notifier).setPreviewPlayback(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load video: $e')),
        );
      }
    }
  }

  MediaFormat _getMediaFormat(String extension) {
    switch (extension) {
      case 'mp4':
        return MediaFormat.mp4;
      case 'mov':
        return MediaFormat.mov;
      case 'mkv':
        return MediaFormat.mkv;
      case 'jpg':
      case 'jpeg':
        return MediaFormat.jpg;
      case 'png':
        return MediaFormat.png;
      case 'webp':
        return MediaFormat.webm;
      default:
        return MediaFormat.mp4;
    }
  }

  @override
  Widget build(BuildContext context) {
    final editorState = ref.watch(editorStateProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(editorState.project.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_photo_alternate),
            onPressed: _isImporting ? null : _importMedia,
            splashRadius: 20,
            tooltip: 'Import Media',
          ),
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {},
            splashRadius: 20,
          ),
          IconButton(
            icon: const Icon(Icons.more_vert),
            onPressed: () {},
            splashRadius: 20,
          ),
        ],
      ),
      body: Column(
        children: [
          // Preview Player area
          Expanded(
            flex: 3,
            child: Container(
              color: Colors.black,
              child: _buildPreviewPlayer(editorState),
            ),
          ),
          // Timeline
          Expanded(
            flex: 2,
            child: editorState.project.tracks.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.add_photo_alternate,
                            size: 48, color: AppPalette.textHint),
                        const SizedBox(height: 8),
                        Text(
                          'Import media to start editing',
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: AppPalette.textHint),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _isImporting ? null : _importMedia,
                          icon: const Icon(Icons.add_photo_alternate),
                          label: const Text('Import Media'),
                        ),
                      ],
                    ),
                  )
: TimelineWidget(
                  ),
          ),
        ],
      ),
      floatingActionButton: _buildToolFAB(context, ref),
    );
  }

  Widget _buildPreviewPlayer(EditorState editorState) {
    final videoPath = editorState.previewVideoPath;

    if (videoPath == null || _videoController == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.videocam, size: 64, color: AppPalette.textHint),
            const SizedBox(height: 12),
            Text(
              'No video imported',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppPalette.textHint,
                  ),
            ),
          ],
        ),
      );
    }

    if (!_videoController!.value.isInitialized) {
      return const Center(child: CircularProgressIndicator());
    }

    return Stack(
      children: [
        // Video player
        Center(
          child: AspectRatio(
            aspectRatio: _videoController!.value.aspectRatio,
            child: VideoPlayer(_videoController!),
          ),
        ),
        // Play/Pause overlay
        Center(
          child: GestureDetector(
            onTap: () {
              if (editorState.isPreviewPlaying) {
                _videoController?.pause();
              } else {
                _videoController?.play();
              }
              ref.read(editorStateProvider.notifier).togglePreviewPlayback();
            },
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.5),
                shape: BoxShape.circle,
              ),
              child: Icon(
                editorState.isPreviewPlaying ? Icons.pause : Icons.play_arrow,
                color: Colors.white,
                size: 40,
              ),
            ),
          ),
        ),
        // Progress bar at bottom
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: VideoProgressIndicator(_videoController!,
              allowScrubbing: true,
              colors: VideoProgressColors(
                playedColor: AppPalette.primary,
                bufferedColor: AppPalette.primary.withValues(alpha: 0.3),
                backgroundColor: AppPalette.primary.withValues(alpha: 0.5),
              )),
        ),
      ],
    );
  }

  Widget _buildToolFAB(BuildContext context, WidgetRef ref) {
    final editorState = ref.watch(editorStateProvider);

    return FloatingActionButton.extended(
      onPressed: () {
        // Change tool based on current
      },
      icon: Icon(_getToolIcon(editorState.activeTool)),
      label: Text(
        _getToolLabel(editorState.activeTool),
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
      backgroundColor: AppPalette.primary,
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    );
  }

  IconData _getToolIcon(EditorTool tool) {
    switch (tool) {
      case EditorTool.select:
        return Icons.select_all;
      case EditorTool.trim:
        return Icons.content_cut;
      case EditorTool.speed:
        return Icons.speed;
      case EditorTool.transform:
        return Icons.tune;
      case EditorTool.text:
        return Icons.text_fields;
      case EditorTool.sticker:
        return Icons.emoji_emotions;
      case EditorTool.audio:
        return Icons.audiotrack;
      case EditorTool.transition:
        return Icons.swap_horiz;
      case EditorTool.filter:
        return Icons.filter_list;
      default:
        return Icons.circle;
    }
  }

  String _getToolLabel(EditorTool tool) {
    switch (tool) {
      case EditorTool.select:
        return 'Select';
      case EditorTool.trim:
        return 'Trim';
      case EditorTool.speed:
        return 'Speed';
      case EditorTool.transform:
        return 'Transform';
      case EditorTool.text:
        return 'Text';
      case EditorTool.sticker:
        return 'Stickers';
      case EditorTool.audio:
        return 'Audio';
      case EditorTool.transition:
        return 'Transitions';
      case EditorTool.filter:
        return 'Filters';
      default:
        return 'Tool';
    }
  }
}

// ... rest of the file (ProjectsPage, SettingsPage, _SettingsItem) unchanged
class ProjectsPage extends ConsumerWidget {
  const ProjectsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Projects')),
      body: Consumer(
        builder: (context, ref, _) {
          final projects = ProjectManager().getRecentProjects();

          if (projects.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.videocam_off,
                      size: 64, color: AppPalette.textHint),
                  const SizedBox(height: 16),
                  Text(
                    'No projects yet',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(color: AppPalette.textHint),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: projects.length,
            itemBuilder: (context, index) {
              final project = projects[index];
              return RecentProjectItem(
                projectName: project.name,
                date: project.updatedAt,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const EditorPage(),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // App Info
            _buildSettingsCard(context, [
              _SettingsItem(
                  icon: Icons.info_outline,
                  title: 'App Version',
                  subtitle: '1.0.0',
                  onTap: () {}),
              _SettingsItem(
                  icon: Icons.settings,
                  title: 'Device Info',
                  subtitle: 'Android',
                  onTap: () {}),
            ]),
            const SizedBox(height: 16),
            // Export
            _buildSettingsCard(context, [
              _SettingsItem(
                icon: Icons.high_quality,
                title: 'Export Quality',
                subtitle: AppPreferences.instance.exportQuality,
                onTap: () {},
              ),
              _SettingsItem(
                icon: Icons.movie,
                title: 'Default Resolution',
                subtitle:
                    '${AppPreferences.instance.defaultWidth}x${AppPreferences.instance.defaultHeight}',
                onTap: () {},
              ),
            ]),
            const SizedBox(height: 16),
            // AI
            _buildSettingsCard(context, [
              _SettingsItem(
                icon: Icons.auto_awesome,
                title: 'AI Features',
                subtitle: 'Gemini integration',
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const AISettingsScreen())),
              ),
            ]),
            const SizedBox(height: 16),
            // General
            _buildSettingsCard(context, [
              _SettingsItem(
                icon: Icons.language,
                title: 'Language',
                subtitle: AppPreferences.instance.language,
                onTap: () {},
              ),
              _SettingsItem(
                icon: Icons.save,
                title: 'Auto Save',
                subtitle: AppPreferences.instance.autoSave ? 'On' : 'Off',
                onTap: () {},
              ),
              _SettingsItem(
                icon: Icons.notifications,
                title: 'Notifications',
                subtitle:
                    AppPreferences.instance.enableNotifications ? 'On' : 'Off',
                onTap: () {},
              ),
            ]),
            const SizedBox(height: 24),
            // Reset
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () {},
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppPalette.error,
                  side: const BorderSide(color: AppPalette.error),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Reset App Data'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsCard(BuildContext context, List<_SettingsItem> items) {
    return Container(
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: items.map((item) {
          final last = items.last == item;
          return GestureDetector(
            onTap: item.onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Icon(item.icon, color: AppPalette.textSecondary, size: 22),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.title,
                            style: Theme.of(context).textTheme.titleMedium),
                        Text(item.subtitle,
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
        }).toList(),
      ),
    );
  }
}

class _SettingsItem {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  _SettingsItem(
      {required this.icon,
      required this.title,
      required this.subtitle,
      required this.onTap});
}