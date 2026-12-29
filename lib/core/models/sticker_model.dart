import 'package:equatable/equatable.dart';
import 'keyframe_model.dart';

enum StickerType { emoji, png, animated, svg }

class StickerModel extends Equatable {
  final String id;
  final String assetPath;
  final StickerType type;
  final String name;
  final double positionX;
  final double positionY;
  final double scaleX;
  final double scaleY;
  final double rotation;
  final double opacity;
  final double duration;
  final double startOffset;
  final bool isAnimated;
  final List<KeyframeModel> keyframes;
  final bool isLoop;

  const StickerModel({
    required this.id,
    required this.assetPath,
    required this.type,
    required this.name,
    this.positionX = 0.0,
    this.positionY = 0.0,
    this.scaleX = 1.0,
    this.scaleY = 1.0,
    this.rotation = 0.0,
    this.opacity = 1.0,
    this.duration = 5.0,
    this.startOffset = 0.0,
    this.isAnimated = false,
    this.keyframes = const [],
    this.isLoop = true,
  });

  StickerModel copyWith({
    String? id,
    String? assetPath,
    StickerType? type,
    String? name,
    double? positionX,
    double? positionY,
    double? scaleX,
    double? scaleY,
    double? rotation,
    double? opacity,
    double? duration,
    double? startOffset,
    bool? isAnimated,
    List<KeyframeModel>? keyframes,
    bool? isLoop,
  }) {
    return StickerModel(
      id: id ?? this.id,
      assetPath: assetPath ?? this.assetPath,
      type: type ?? this.type,
      name: name ?? this.name,
      positionX: positionX ?? this.positionX,
      positionY: positionY ?? this.positionY,
      scaleX: scaleX ?? this.scaleX,
      scaleY: scaleY ?? this.scaleY,
      rotation: rotation ?? this.rotation,
      opacity: opacity ?? this.opacity,
      duration: duration ?? this.duration,
      startOffset: startOffset ?? this.startOffset,
      isAnimated: isAnimated ?? this.isAnimated,
      keyframes: keyframes ?? this.keyframes,
      isLoop: isLoop ?? this.isLoop,
    );
  }

  @override
  List<Object?> get props => [id, name];
}
