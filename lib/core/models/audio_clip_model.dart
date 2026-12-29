import 'package:equatable/equatable.dart';
import 'keyframe_model.dart';

enum AudioType { background, voiceover, sound_effect, extracted }

class AudioClipModel extends Equatable {
  final String id;
  final String assetPath;
  final AudioType type;
  final double duration;
  final double startTime;
  final double volume;
  final bool isMuted;
  final bool isFadeIn;
  final bool isFadeOut;
  final double fadeInDuration;
  final double fadeOutDuration;
  final bool isOriginalMuted;
  final double pitch;
  final double speed;
  final List<KeyframeModel> keyframes;

  const AudioClipModel({
    required this.id,
    required this.assetPath,
    required this.type,
    required this.duration,
    this.startTime = 0,
    this.volume = 1.0,
    this.isMuted = false,
    this.isFadeIn = false,
    this.isFadeOut = false,
    this.fadeInDuration = 0.5,
    this.fadeOutDuration = 0.5,
    this.isOriginalMuted = false,
    this.pitch = 1.0,
    this.speed = 1.0,
    this.keyframes = const [],
  });

  AudioClipModel copyWith({
    String? id,
    String? assetPath,
    AudioType? type,
    double? duration,
    double? startTime,
    double? volume,
    bool? isMuted,
    bool? isFadeIn,
    bool? isFadeOut,
    double? fadeInDuration,
    double? fadeOutDuration,
    bool? isOriginalMuted,
    double? pitch,
    double? speed,
    List<KeyframeModel>? keyframes,
  }) {
    return AudioClipModel(
      id: id ?? this.id,
      assetPath: assetPath ?? this.assetPath,
      type: type ?? this.type,
      duration: duration ?? this.duration,
      startTime: startTime ?? this.startTime,
      volume: volume ?? this.volume,
      isMuted: isMuted ?? this.isMuted,
      isFadeIn: isFadeIn ?? this.isFadeIn,
      isFadeOut: isFadeOut ?? this.isFadeOut,
      fadeInDuration: fadeInDuration ?? this.fadeInDuration,
      fadeOutDuration: fadeOutDuration ?? this.fadeOutDuration,
      isOriginalMuted: isOriginalMuted ?? this.isOriginalMuted,
      pitch: pitch ?? this.pitch,
      speed: speed ?? this.speed,
      keyframes: keyframes ?? this.keyframes,
    );
  }

  @override
  List<Object?> get props => [id, type];
}
