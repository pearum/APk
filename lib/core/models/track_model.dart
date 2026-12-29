import 'package:equatable/equatable.dart';
import 'clip_model.dart';

enum TrackType { video, overlay, audio, text, sticker }

class TrackModel extends Equatable {
  final String id;
  final TrackType type;
  final String name;
  final bool isVisible;
  final bool isLocked;
  final List<ClipModel> clips;
  final double volume;
  final bool isMuted;

  const TrackModel({
    required this.id,
    required this.type,
    this.name = 'Track',
    this.isVisible = true,
    this.isLocked = false,
    this.clips = const [],
    this.volume = 1.0,
    this.isMuted = false,
  });

  TrackModel copyWith({
    String? id,
    TrackType? type,
    String? name,
    bool? isVisible,
    bool? isLocked,
    List<ClipModel>? clips,
    double? volume,
    bool? isMuted,
  }) {
    return TrackModel(
      id: id ?? this.id,
      type: type ?? this.type,
      name: name ?? this.name,
      isVisible: isVisible ?? this.isVisible,
      isLocked: isLocked ?? this.isLocked,
      clips: clips ?? this.clips,
      volume: volume ?? this.volume,
      isMuted: isMuted ?? this.isMuted,
    );
  }

  void addClip(ClipModel clip) {
    clips.add(clip);
    clips.sort((a, b) => a.startTime.compareTo(b.startTime));
  }

  void removeClip(String clipId) {
    clips.removeWhere((c) => c.id == clipId);
  }

  @override
  List<Object?> get props => [id, type, clips];
}
