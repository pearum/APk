import 'package:equatable/equatable.dart';
import 'keyframe_model.dart';

enum ClipType { video, image, audio, text }

enum MediaFormat { mp4, mov, mkv, jpg, png, mp3, wav, aac, webm }

class ClipModel extends Equatable {
  final String id;
  final String assetPath;
  final String thumbnailPath;
  final ClipType type;
  final MediaFormat format;
  final double duration;
  final double startTime;
  final double endTime;
  final double speed;
  final bool isMuted;
  final Map<String, dynamic> metadata;
  final List<KeyframeModel> keyframes;

  const ClipModel({
    required this.id,
    required this.assetPath,
    required this.thumbnailPath,
    required this.type,
    required this.format,
    required this.duration,
    this.startTime = 0,
    this.endTime = 0,
    this.speed = 1.0,
    this.isMuted = false,
    this.metadata = const {},
    this.keyframes = const [],
  });

  ClipModel copyWith({
    String? id,
    String? assetPath,
    String? thumbnailPath,
    ClipType? type,
    MediaFormat? format,
    double? duration,
    double? startTime,
    double? endTime,
    double? speed,
    bool? isMuted,
    Map<String, dynamic>? metadata,
    List<KeyframeModel>? keyframes,
  }) {
    return ClipModel(
      id: id ?? this.id,
      assetPath: assetPath ?? this.assetPath,
      thumbnailPath: thumbnailPath ?? this.thumbnailPath,
      type: type ?? this.type,
      format: format ?? this.format,
      duration: duration ?? this.duration,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      speed: speed ?? this.speed,
      isMuted: isMuted ?? this.isMuted,
      metadata: metadata ?? this.metadata,
      keyframes: keyframes ?? this.keyframes,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'assetPath': assetPath,
    'thumbnailPath': thumbnailPath,
    'type': type.index,
    'format': format.index,
    'duration': duration,
    'startTime': startTime,
    'endTime': endTime,
    'speed': speed,
    'isMuted': isMuted,
    'metadata': metadata,
    'keyframes': keyframes.map((k) => k.toJson()).toList(),
  };

  factory ClipModel.fromJson(Map<String, dynamic> json) => ClipModel(
    id: json['id'],
    assetPath: json['assetPath'],
    thumbnailPath: json['thumbnailPath'],
    type: ClipType.values[json['type']],
    format: MediaFormat.values[json['format']],
    duration: json['duration'].toDouble(),
    startTime: json['startTime'].toDouble(),
    endTime: json['endTime'].toDouble(),
    speed: (json['speed'] as num?)?.toDouble() ?? 1.0,
    isMuted: json['isMuted'] ?? false,
    metadata: Map<String, dynamic>.from(json['metadata'] ?? {}),
    keyframes: (json['keyframes'] as List?)
            ?.map((k) => KeyframeModel.fromJson(k as Map<String, dynamic>))
            .toList() ?? [],
  );

  @override
  List<Object?> get props => [id, assetPath, type, duration, speed];
}
