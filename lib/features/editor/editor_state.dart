import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/project_model.dart';
import '../../../core/models/track_model.dart';
import '../../../core/models/clip_model.dart';
import '../../services/storage/project_storage_service.dart';

enum EditorTool {
  select,
  trim,
  speed,
  transform,
  text,
  sticker,
  audio,
  transition,
  filter
}

enum PlaybackState { idle, playing, paused, stopped }

class EditorState {
  final ProjectModel project;
  final EditorTool activeTool;
  final PlaybackState playbackState;
  final double playbackPosition;
  final double zoomLevel;
  final int selectedClipId;
  final int selectedTrackIndex;
  final bool isDragging;
  final bool isSnapEnabled;
  final List<int> selectedClipIds;
  final String searchQuery;
  final String? previewVideoPath;
  final bool isPreviewPlaying;

  const EditorState({
    required this.project,
    this.activeTool = EditorTool.select,
    this.playbackState = PlaybackState.idle,
    this.playbackPosition = 0,
    this.zoomLevel = 1.0,
    this.selectedClipId = -1,
    this.selectedTrackIndex = -1,
    this.isDragging = false,
    this.isSnapEnabled = true,
    this.selectedClipIds = const [],
    this.searchQuery = '',
    this.previewVideoPath,
    this.isPreviewPlaying = false,
  });

  EditorState copyWith({
    ProjectModel? project,
    EditorTool? activeTool,
    PlaybackState? playbackState,
    double? playbackPosition,
    double? zoomLevel,
    int? selectedClipId,
    int? selectedTrackIndex,
    bool? isDragging,
    bool? isSnapEnabled,
    List<int>? selectedClipIds,
    String? searchQuery,
    String? previewVideoPath,
    bool? isPreviewPlaying,
  }) {
    return EditorState(
      project: project ?? this.project,
      activeTool: activeTool ?? this.activeTool,
      playbackState: playbackState ?? this.playbackState,
      playbackPosition: playbackPosition ?? this.playbackPosition,
      zoomLevel: zoomLevel ?? this.zoomLevel,
      selectedClipId: selectedClipId ?? this.selectedClipId,
      selectedTrackIndex: selectedTrackIndex ?? this.selectedTrackIndex,
      isDragging: isDragging ?? this.isDragging,
      isSnapEnabled: isSnapEnabled ?? this.isSnapEnabled,
      selectedClipIds: selectedClipIds ?? this.selectedClipIds,
      searchQuery: searchQuery ?? this.searchQuery,
      previewVideoPath: previewVideoPath ?? this.previewVideoPath,
      isPreviewPlaying: isPreviewPlaying ?? this.isPreviewPlaying,
    );
  }

  TrackModel? getSelectedTrack() {
    if (selectedTrackIndex >= 0 && selectedTrackIndex < project.tracks.length) {
      return project.tracks[selectedTrackIndex];
    }
    return null;
  }

  ClipModel? getSelectedClip() {
    if (selectedClipId >= 0) {
      for (final track in project.tracks) {
        for (final clip in track.clips) {
          if (clip.id == selectedClipId.toString()) return clip;
        }
      }
    }
    return null;
  }
}

class EditorNotifier extends StateNotifier<EditorState> {
  final ProjectStorageService _storage;

  EditorNotifier(
      {required ProjectModel project, required ProjectStorageService storage})
      : _storage = storage,
        super(EditorState(project: project));

  void setActiveTool(EditorTool tool) {
    state = state.copyWith(activeTool: tool);
  }

  void setPlaybackState(PlaybackState playbackState) {
    state = state.copyWith(playbackState: playbackState);
  }

  void setPlaybackPosition(double position) {
    state = state.copyWith(
        playbackPosition: position.clamp(0, state.project.duration));
  }

  void setZoomLevel(double zoom) {
    state = state.copyWith(zoomLevel: zoom.clamp(0.5, 10.0));
  }

  void selectClip(int clipId, {int? trackIndex}) {
    state = state.copyWith(
      selectedClipId: clipId,
      selectedTrackIndex: trackIndex ?? state.selectedTrackIndex,
    );
  }

  void selectTrack(int trackIndex) {
    state = state.copyWith(selectedTrackIndex: trackIndex);
  }

  void addClipToTrack(ClipModel clip, int trackIndex) {
    var project = state.project.copyWith();
    if (trackIndex < project.tracks.length) {
      final tracks = List<TrackModel>.from(project.tracks);
      tracks[trackIndex] = tracks[trackIndex]
          .copyWith(clips: [...tracks[trackIndex].clips, clip]);
      project = project.copyWith(tracks: tracks);
    }
    state = state.copyWith(project: project);
    _saveProject();
  }

  void removeClip(String clipId) {
    final project = state.project.copyWith();
    for (int i = 0; i < project.tracks.length; i++) {
      final clips = List<ClipModel>.from(project.tracks[i].clips);
      clips.removeWhere((c) => c.id == clipId);
      project.tracks[i] = project.tracks[i].copyWith(clips: clips);
    }
    state = state.copyWith(project: project);
    _saveProject();
  }

  void splitClip(String clipId, double splitTime) {
    final project = state.project.copyWith();
    for (int i = 0; i < project.tracks.length; i++) {
      final track = project.tracks[i];
      final clipIndex = track.clips.indexWhere((c) => c.id == clipId);
      if (clipIndex >= 0) {
        final clip = track.clips[clipIndex];
        final originalDuration = clip.duration;

        final firstClip = clip.copyWith(
          endTime: splitTime,
          duration: splitTime - clip.startTime,
        );

        final secondClip = clip.copyWith(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          startTime: splitTime,
          duration: originalDuration - (splitTime - clip.startTime),
        );

        final clips = List<ClipModel>.from(track.clips);
        clips[clipIndex] = firstClip;
        clips.insert(clipIndex + 1, secondClip);
        project.tracks[i] = track.copyWith(clips: clips);
        break;
      }
    }
    state = state.copyWith(project: project);
    _saveProject();
  }

  void deleteClip(String clipId) {
    removeClip(clipId);
  }

  void duplicateClip(String clipId) {
    final project = state.project.copyWith();
    for (int i = 0; i < project.tracks.length; i++) {
      final track = project.tracks[i];
      final clipIndex = track.clips.indexWhere((c) => c.id == clipId);
      if (clipIndex >= 0) {
        final clip = track.clips[clipIndex];
        final newClip = clip.copyWith(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          startTime: clip.endTime + 0.5,
        );
        final clips = List<ClipModel>.from(track.clips)
          ..insert(clipIndex + 1, newClip);
        project.tracks[i] = track.copyWith(clips: clips);
        break;
      }
    }
    state = state.copyWith(project: project);
    _saveProject();
  }

  void updateClipSpeed(String clipId, double speed) {
    final project = state.project.copyWith();
    for (int i = 0; i < project.tracks.length; i++) {
      final clips = List<ClipModel>.from(project.tracks[i].clips);
      final index = clips.indexWhere((c) => c.id == clipId);
      if (index >= 0) {
        clips[index] = clips[index].copyWith(speed: speed);
        project.tracks[i] = project.tracks[i].copyWith(clips: clips);
        break;
      }
    }
    state = state.copyWith(project: project);
    _saveProject();
  }

  void applyTransition(String clipId, String transitionId) {
    // Transition would be applied in the project model
    // This is a placeholder for the transition application logic
  }

  void toggleSnapEnabled() {
    state = state.copyWith(isSnapEnabled: !state.isSnapEnabled);
  }

  void setPreviewVideo(String? videoPath) {
    state = state.copyWith(previewVideoPath: videoPath, isPreviewPlaying: false);
  }

  void togglePreviewPlayback() {
    state = state.copyWith(isPreviewPlaying: !state.isPreviewPlaying);
  }

  void setPreviewPlayback(bool playing) {
    state = state.copyWith(isPreviewPlaying: playing);
  }

  void moveClip(String clipId, double deltaTime) {
    final project = state.project.copyWith();
    for (int i = 0; i < project.tracks.length; i++) {
      final clips = List<ClipModel>.from(project.tracks[i].clips);
      final index = clips.indexWhere((c) => c.id == clipId);
      if (index >= 0) {
        clips[index] = clips[index].copyWith(
          startTime: clips[index].startTime + deltaTime,
        );
        project.tracks[i] = project.tracks[i].copyWith(clips: clips);
        break;
      }
    }
    state = state.copyWith(project: project);
  }

  void trimClip(String clipId, double newStartTime, double newEndTime) {
    final project = state.project.copyWith();
    for (int i = 0; i < project.tracks.length; i++) {
      final clips = List<ClipModel>.from(project.tracks[i].clips);
      final index = clips.indexWhere((c) => c.id == clipId);
      if (index >= 0) {
        clips[index] = clips[index].copyWith(
          startTime: newStartTime,
          endTime: newEndTime,
          duration: newEndTime - newStartTime,
        );
        project.tracks[i] = project.tracks[i].copyWith(clips: clips);
        break;
      }
    }
    state = state.copyWith(project: project);
    _saveProject();
  }

  void setProject(ProjectModel project) {
    state = state.copyWith(project: project);
  }

  @override
  void dispose() {
    _saveProject();
  }

  void _saveProject() {
    try {
      _storage.saveProject(state.project);
      _storage.addToRecent(state.project.id);
    } catch (e) {
      // Auto-save error, non-critical
    }
  }
}

final editorStateProvider =
    StateNotifierProvider<EditorNotifier, EditorState>((ref) {
  final storage = ref.read(projectStorageServiceProvider);
  return EditorNotifier(
    project: ProjectModel(
      id: 'default_project',
      name: 'Untitled Project',
      projectPath: '',
      thumbnailPath: '',
      duration: 0,
      tracks: [],
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    ),
    storage: storage,
  );
});

class ClipSelectionNotifier extends StateNotifier<List<int>> {
  ClipSelectionNotifier() : super([]);

  void toggleSelection(int clipId) {
    final current = List<int>.from(state);
    if (current.contains(clipId)) {
      current.remove(clipId);
    } else {
      current.add(clipId);
    }
    state = current;
  }

  void clearSelection() {
    state = [];
  }

  void selectAll(List<int> clipIds) {
    state = List<int>.from(clipIds);
  }
}

final clipSelectionProvider =
    StateNotifierProvider<ClipSelectionNotifier, List<int>>((ref) {
  return ClipSelectionNotifier();
});
