import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/models/clip_model.dart';
import '../../../core/models/track_model.dart';
import '../../../core/models/project_model.dart';
import '../../../core/models/transition_model.dart';
import '../../../core/utils/format_utils.dart';
import '../../../core/utils/time_utils.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_palette.dart';
import '../editor_state.dart';

class TimelineWidget extends ConsumerWidget {
  const TimelineWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final editorState = ref.watch(editorStateProvider);
    final project = editorState.project;
    final zoomLevel = editorState.zoomLevel;
    final playbackPosition = editorState.playbackPosition;

    return Container(
      height: 200,
      color: AppPalette.timelineBackground,
      child: Column(
        children: [
          // Zoom controls
          _buildZoomControls(context, ref, editorState, zoomLevel),
          // Tracks
          Expanded(
            child: GestureDetector(
              onHorizontalDragUpdate: (details) {
                final trackWidth = MediaQuery.of(context).size.width * zoomLevel;
                final positionDelta =
                    details.delta.dx / trackWidth * project.duration;
                ref
                    .read(editorStateProvider.notifier)
                    .setPlaybackPosition((playbackPosition + positionDelta)
                        .clamp(0, project.duration));
              },
              onDoubleTap: () {
                ref.read(editorStateProvider.notifier).setPlaybackPosition(0);
              },
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: project.tracks.length,
                itemBuilder: (context, index) {
                  final track = project.tracks[index];
                  return _buildTrack(
                      context, ref, editorState, project, track, index);
                },
              ),
            ),
          ),
          // Playback cursor
          _buildPlaybackCursor(context, project, playbackPosition),
        ],
      ),
    );
  }

  Widget _buildZoomControls(BuildContext context, WidgetRef ref,
      EditorState editorState, double zoomLevel) {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.zoom_out,
                color: AppPalette.textSecondary, size: 20),
            onPressed: () =>
                ref.read(editorStateProvider.notifier).setZoomLevel(zoomLevel - 0.5),
            splashRadius: 18,
          ),
          Text(
            '${(zoomLevel * 100).round()}%',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppPalette.textSecondary,
                ),
          ),
          IconButton(
            icon: const Icon(Icons.zoom_in,
                color: AppPalette.textSecondary, size: 20),
            onPressed: () =>
                ref.read(editorStateProvider.notifier).setZoomLevel(zoomLevel + 0.5),
            splashRadius: 18,
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: Icon(
                editorState.isPreviewPlaying
                    ? Icons.pause
                    : Icons.play_arrow,
                color: AppPalette.primary,
                size: 22),
            onPressed: () {
              ref.read(editorStateProvider.notifier).togglePreviewPlayback();
            },
            splashRadius: 18,
          ),
        ],
      ),
    );
  }

  Widget _buildTrack(
      BuildContext context,
      WidgetRef ref,
      EditorState editorState,
      ProjectModel project,
      TrackModel track,
      int trackIndex) {
    final screenWidth = MediaQuery.of(context).size.width;
    final trackWidth = screenWidth * editorState.zoomLevel;

    return Container(
      width: trackWidth,
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Track header
          Container(
            height: 28,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: trackIndex == editorState.selectedTrackIndex
                  ? AppPalette.primary.withValues(alpha: 0.15)
                  : AppPalette.timelineTrack,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _getTrackColor(track.type.name),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  track.type.name.toUpperCase(),
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppPalette.textSecondary,
                        fontSize: 9,
                      ),
                ),
                const Spacer(),
                if (editorState.isSnapEnabled)
                  Icon(Icons.attach_file,
                      size: 12,
                      color: AppPalette.primary.withValues(alpha: 0.7)),
              ],
            ),
          ),
          const SizedBox(height: 4),
          // Clips
          ClipPath(
            clipper: _TrackClipPath(),
            child: Container(
              height: 100,
              color: AppPalette.timelineTrack.withValues(alpha: 0.5),
              child: Stack(
                children: [
                  // Timeline grid lines
                  ..._buildGridLines(trackWidth, project),
                  // Clips
                  ...track.clips.map((clip) => _buildClip(
                      context, ref, editorState, project, trackWidth, clip)),
                  // Playback cursor overlay
                  _buildCursorOverlay(trackWidth, project, editorState.playbackPosition),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildGridLines(double trackWidth, ProjectModel project) {
    final widgets = <Widget>[];
    final seconds = [0, 1, 2, 3, 4, 5, 10, 15, 20, 30, 60];

    for (final sec in seconds) {
      if (sec <= project.duration) {
        final left = (sec / project.duration) * trackWidth;
        widgets.add(
          Positioned(
            left: left,
            top: 0,
            bottom: 0,
            child: Container(
              width: 1,
              color: AppPalette.divider.withValues(alpha: 0.3),
            ),
          ),
        );
      }
    }
    return widgets;
  }

  Widget _buildClip(
      BuildContext context,
      WidgetRef ref,
      EditorState editorState,
      ProjectModel project,
      double trackWidth,
      ClipModel clip) {
    final left = (clip.startTime / project.duration) * trackWidth;
    final width = (clip.duration / project.duration) * trackWidth;
    final isSelected =
        clip.id.toString() == editorState.selectedClipId.toString();

    return Positioned(
      left: left,
      width: width.clamp(2, double.infinity),
      child: GestureDetector(
        onTap: () {
          ref.read(editorStateProvider.notifier).selectClip(int.parse(clip.id),
              trackIndex: editorState.project.tracks
                  .indexWhere((t) => t.clips.any((c) => c.id == clip.id)));
        },
        onLongPressStart: (_) {
          ref.read(editorStateProvider.notifier).selectClip(int.parse(clip.id));
        },
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 2, horizontal: 1),
          decoration: BoxDecoration(
            color: _getClipColor(clip.type)
                .withValues(alpha: isSelected ? 0.9 : 0.6),
            borderRadius: BorderRadius.circular(6),
            border: isSelected
                ? Border.all(color: Colors.white, width: 2)
                : Border.all(color: Colors.transparent),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                        color: AppPalette.primary.withValues(alpha: 0.5),
                        blurRadius: 8)
                  ]
                : [],
          ),
          child: Stack(
            children: [
              // Clip content
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    clip.type.name.toUpperCase(),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: Colors.white,
                          fontSize: 9,
                        ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              // Duration label
              if (width > 40)
                Align(
                  alignment: Alignment.bottomRight,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Text(
                      FormatUtils.formatDuration(clip.duration / clip.speed),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: Colors.white70,
                            fontSize: 8,
                          ),
                    ),
                  ),
                ),
              // Speed indicator
              if (clip.speed != 1.0)
                Positioned(
                  top: 2,
                  right: 2,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: Text(
                      '${clip.speed}x',
                      style: const TextStyle(color: Colors.white, fontSize: 8),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCursorOverlay(
      double trackWidth, ProjectModel project, double playbackPosition) {
    final cursorLeft = (playbackPosition / project.duration) * trackWidth;
    return Positioned(
      left: cursorLeft,
      top: 0,
      bottom: 0,
      width: 2,
      child: Container(
        color: AppPalette.timelineCursor,
        child:
            const VerticalDivider(width: 2, color: AppPalette.timelineCursor),
      ),
    );
  }

  Widget _buildPlaybackCursor(BuildContext context, ProjectModel project,
      double playbackPosition) {
    return Container(
      height: 30,
      color: AppPalette.surface,
      child: Row(
        children: [
          Container(
            width: 80,
            alignment: Alignment.center,
            child: Text(
              FormatUtils.formatTimecode(playbackPosition),
              style: const TextStyle(
                fontFamily: 'SpaceGrotesk',
                color: AppPalette.timelineCursor,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const Expanded(
            child: Divider(height: 1, color: AppPalette.divider),
          ),
          Container(
            width: 80,
            alignment: Alignment.centerRight,
            child: Text(
              FormatUtils.formatTimecode(project.duration),
              style: const TextStyle(
                fontFamily: 'SpaceGrotesk',
                color: AppPalette.textHint,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getTrackColor(String trackType) {
    switch (trackType) {
      case 'video':
        return AppPalette.primary;
      case 'overlay':
        return AppPalette.secondary;
      case 'audio':
        return AppPalette.success;
      case 'text':
        return AppPalette.info;
      case 'sticker':
        return AppPalette.warning;
      default:
        return AppPalette.textHint;
    }
  }

  Color _getClipColor(ClipType type) {
    switch (type) {
      case ClipType.video:
        return AppPalette.primary;
      case ClipType.image:
        return AppPalette.success;
      case ClipType.audio:
        return AppPalette.accent;
      case ClipType.text:
        return AppPalette.info;
      default:
        return AppPalette.textSecondary;
    }
  }
}

class _TrackClipPath extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.moveTo(0, 0);
    path.lineTo(size.width, 0);
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}