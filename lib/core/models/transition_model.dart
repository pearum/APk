import 'package:equatable/equatable.dart';

enum TransitionType {
  fade,
  slideLeft,
  slideRight,
  slideUp,
  slideDown,
  zoomIn,
  zoomOut,
  wipeRight,
  wipeLeft,
  wipeUp,
  wipeDown,
  circleCenter,
  circleOut,
  diamond,
  pixelate,
  blur,
  flash,
  dissolve,
  none,
}

const Map<TransitionType, String> transitionNames = {
  TransitionType.fade: 'Fade',
  TransitionType.slideLeft: 'Slide Left',
  TransitionType.slideRight: 'Slide Right',
  TransitionType.slideUp: 'Slide Up',
  TransitionType.slideDown: 'Slide Down',
  TransitionType.zoomIn: 'Zoom In',
  TransitionType.zoomOut: 'Zoom Out',
  TransitionType.wipeRight: 'Wipe Right',
  TransitionType.wipeLeft: 'Wipe Left',
  TransitionType.wipeUp: 'Wipe Up',
  TransitionType.wipeDown: 'Wipe Down',
  TransitionType.circleCenter: 'Circle',
  TransitionType.circleOut: 'Circle Out',
  TransitionType.diamond: 'Diamond',
  TransitionType.pixelate: 'Pixelate',
  TransitionType.blur: 'Blur',
  TransitionType.flash: 'Flash',
  TransitionType.dissolve: 'Dissolve',
  TransitionType.none: 'None',
};

class TransitionModel extends Equatable {
  final String id;
  final TransitionType type;
  final double duration;
  final bool isReverse;

  const TransitionModel({
    required this.id,
    required this.type,
    this.duration = 0.5,
    this.isReverse = false,
  });

  TransitionModel copyWith({
    String? id,
    TransitionType? type,
    double? duration,
    bool? isReverse,
  }) {
    return TransitionModel(
      id: id ?? this.id,
      type: type ?? this.type,
      duration: duration ?? this.duration,
      isReverse: isReverse ?? this.isReverse,
    );
  }

  String get ffmpegComplexFilter {
    switch (type) {
      case TransitionType.fade:
        return 'fade';
      case TransitionType.slideLeft:
        return 'slideleft';
      case TransitionType.zoomIn:
        return 'zoomin';
      case TransitionType.blur:
        return 'boxblur';
      default:
        return 'fade';
    }
  }

  @override
  List<Object?> get props => [id, type, duration];
}
