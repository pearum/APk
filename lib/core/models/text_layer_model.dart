import 'package:equatable/equatable.dart';
import 'dart:ui';
import 'keyframe_model.dart';

enum TextAlignType { left, center, right, justify }

enum TextAnimationType {
  none,
  fade,
  pop,
  typewriter,
  slideUp,
  slideDown,
  slideLeft,
  slideRight,
  zoomIn,
  bounce,
  wobble,
  flip,
}

class TextLayerModel extends Equatable {
  final String id;
  final String text;
  final String fontFamily;
  final double fontSize;
  final Color color;
  final Color backgroundColor;
  final TextAlignType alignment;
  final bool isBold;
  final bool isItalic;
  final double opacity;
  final double rotation;
  final double scaleX;
  final double scaleY;
  final double positionX;
  final double positionY;
  final TextAnimationType animationType;
  final double animationDuration;
  final double startOffset;
  final List<KeyframeModel> keyframes;
  final bool isBoldOutline;
  final Color outlineColor;
  final double outlineWidth;

  const TextLayerModel({
    required this.id,
    required this.text,
    this.fontFamily = 'Inter',
    this.fontSize = 24.0,
    this.color = const Color(0xFFFFFFFF),
    this.backgroundColor = const Color(0x00000000),
    this.alignment = TextAlignType.center,
    this.isBold = false,
    this.isItalic = false,
    this.opacity = 1.0,
    this.rotation = 0.0,
    this.scaleX = 1.0,
    this.scaleY = 1.0,
    this.positionX = 0.0,
    this.positionY = 0.0,
    this.animationType = TextAnimationType.none,
    this.animationDuration = 0.5,
    this.startOffset = 0.0,
    this.keyframes = const [],
    this.isBoldOutline = false,
    this.outlineColor = const Color(0x00000000),
    this.outlineWidth = 0.0,
  });

  TextLayerModel copyWith({
    String? id,
    String? text,
    String? fontFamily,
    double? fontSize,
    Color? color,
    Color? backgroundColor,
    TextAlignType? alignment,
    bool? isBold,
    bool? isItalic,
    double? opacity,
    double? rotation,
    double? scaleX,
    double? scaleY,
    double? positionX,
    double? positionY,
    TextAnimationType? animationType,
    double? animationDuration,
    double? startOffset,
    List<KeyframeModel>? keyframes,
    bool? isBoldOutline,
    Color? outlineColor,
    double? outlineWidth,
  }) {
    return TextLayerModel(
      id: id ?? this.id,
      text: text ?? this.text,
      fontFamily: fontFamily ?? this.fontFamily,
      fontSize: fontSize ?? this.fontSize,
      color: color ?? this.color,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      alignment: alignment ?? this.alignment,
      isBold: isBold ?? this.isBold,
      isItalic: isItalic ?? this.isItalic,
      opacity: opacity ?? this.opacity,
      rotation: rotation ?? this.rotation,
      scaleX: scaleX ?? this.scaleX,
      scaleY: scaleY ?? this.scaleY,
      positionX: positionX ?? this.positionX,
      positionY: positionY ?? this.positionY,
      animationType: animationType ?? this.animationType,
      animationDuration: animationDuration ?? this.animationDuration,
      startOffset: startOffset ?? this.startOffset,
      keyframes: keyframes ?? this.keyframes,
      isBoldOutline: isBoldOutline ?? this.isBoldOutline,
      outlineColor: outlineColor ?? this.outlineColor,
      outlineWidth: outlineWidth ?? this.outlineWidth,
    );
  }

  @override
  List<Object?> get props => [id, text];
}
