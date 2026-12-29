import 'package:equatable/equatable.dart';
import 'track_model.dart';

enum ProjectStatus { draft, editing, exporting, completed }

class ProjectModel extends Equatable {
  final String id;
  final String name;
  final String projectPath;
  final String thumbnailPath;
  final double duration;
  final int width;
  final int height;
  final double fps;
  final ProjectStatus status;
  final List<TrackModel> tracks;
  final DateTime createdAt;
  final DateTime updatedAt;
  final Map<String, dynamic> settings;

  const ProjectModel({
    required this.id,
    required this.name,
    required this.projectPath,
    required this.thumbnailPath,
    required this.duration,
    this.width = 1920,
    this.height = 1080,
    this.fps = 30.0,
    this.status = ProjectStatus.draft,
    this.tracks = const [],
    required this.createdAt,
    required this.updatedAt,
    this.settings = const {},
  });

  ProjectModel copyWith({
    String? id,
    String? name,
    String? projectPath,
    String? thumbnailPath,
    double? duration,
    int? width,
    int? height,
    double? fps,
    ProjectStatus? status,
    List<TrackModel>? tracks,
    DateTime? createdAt,
    DateTime? updatedAt,
    Map<String, dynamic>? settings,
  }) {
    return ProjectModel(
      id: id ?? this.id,
      name: name ?? this.name,
      projectPath: projectPath ?? this.projectPath,
      thumbnailPath: thumbnailPath ?? this.thumbnailPath,
      duration: duration ?? this.duration,
      width: width ?? this.width,
      height: height ?? this.height,
      fps: fps ?? this.fps,
      status: status ?? this.status,
      tracks: tracks ?? this.tracks,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      settings: settings ?? this.settings,
    );
  }

  double get totalDuration => duration;

  void recalculateDuration() {
    double maxEnd = 0;
    for (final track in tracks) {
      for (final clip in track.clips) {
        final end = clip.startTime + clip.duration / clip.speed;
        if (end > maxEnd) maxEnd = end;
      }
    }
    // Note: duration is final, so we can't modify it directly.
    // Use copyWith instead: project = project.copyWith(duration: maxEnd);
  }

  @override
  List<Object?> get props => [id, name, duration];
}
