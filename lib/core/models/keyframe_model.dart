import 'package:equatable/equatable.dart';

enum KeyframeProperty { positionX, positionY, scaleX, scaleY, rotation, opacity }

class KeyframeModel extends Equatable {
  final String id;
  final KeyframeProperty property;
  final double time;
  final double value;
  final String curve;

  const KeyframeModel({
    required this.id,
    required this.property,
    required this.time,
    required this.value,
    this.curve = 'linear',
  });

  KeyframeModel copyWith({
    String? id,
    KeyframeProperty? property,
    double? time,
    double? value,
    String? curve,
  }) {
    return KeyframeModel(
      id: id ?? this.id,
      property: property ?? this.property,
      time: time ?? this.time,
      value: value ?? this.value,
      curve: curve ?? this.curve,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'property': property.index,
    'time': time,
    'value': value,
    'curve': curve,
  };

  factory KeyframeModel.fromJson(Map<String, dynamic> json) => KeyframeModel(
    id: json['id'],
    property: KeyframeProperty.values[json['property']],
    time: json['time'].toDouble(),
    value: json['value'].toDouble(),
    curve: json['curve'] ?? 'linear',
  );

  @override
  List<Object?> get props => [id, property, time];
}
