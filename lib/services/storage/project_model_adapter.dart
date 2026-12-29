import 'package:hive/hive.dart';
import 'dart:ui';
import '../../../core/models/project_model.dart';
import '../../../core/models/track_model.dart';
import '../../../core/models/clip_model.dart';
import '../../../core/models/audio_clip_model.dart';
import '../../../core/models/text_layer_model.dart';
import '../../../core/models/sticker_model.dart';
import '../../../core/models/transition_model.dart';
import '../../../core/models/filter_model.dart';
import '../../../core/models/keyframe_model.dart';
import '../../../core/models/export_settings_model.dart';

class ProjectModelAdapter extends TypeAdapter<ProjectModel> {
  @override
  final int typeId = 0;

  @override
  ProjectModel read(BinaryReader reader) {
    return ProjectModel(
      id: reader.read(),
      name: reader.read(),
      projectPath: reader.read(),
      thumbnailPath: reader.read(),
      duration: reader.read(),
      width: reader.read(),
      height: reader.read(),
      fps: reader.read(),
      status: ProjectStatus.values[reader.read()],
      tracks: (reader.read() as List).cast<TrackModel>(),
      createdAt: reader.read(),
      updatedAt: reader.read(),
      settings: Map<String, dynamic>.from(reader.read() as Map),
    );
  }

  @override
  void write(BinaryWriter writer, ProjectModel obj) {
    writer.write(obj.id);
    writer.write(obj.name);
    writer.write(obj.projectPath);
    writer.write(obj.thumbnailPath);
    writer.write(obj.duration);
    writer.write(obj.width);
    writer.write(obj.height);
    writer.write(obj.fps);
    writer.write(ProjectStatus.values.indexOf(obj.status));
    writer.write(obj.tracks);
    writer.write(obj.createdAt);
    writer.write(obj.updatedAt);
    writer.write(obj.settings);
  }
}

class TrackModelAdapter extends TypeAdapter<TrackModel> {
  @override
  final int typeId = 1;

  @override
  TrackModel read(BinaryReader reader) {
    return TrackModel(
      id: reader.read(),
      type: TrackType.values[reader.read()],
      name: reader.read(),
      clips: (reader.read() as List).cast<ClipModel>(),
      volume: reader.read(),
      isMuted: reader.read(),
      isLocked: reader.read(),
    );
  }

  @override
  void write(BinaryWriter writer, TrackModel obj) {
    writer.write(obj.id);
    writer.write(TrackType.values.indexOf(obj.type));
    writer.write(obj.name);
    writer.write(obj.clips);
    writer.write(obj.volume);
    writer.write(obj.isMuted);
    writer.write(obj.isLocked);
  }
}

class ClipModelAdapter extends TypeAdapter<ClipModel> {
  @override
  final int typeId = 2;

  @override
  ClipModel read(BinaryReader reader) {
    final id = reader.read() as String;
    final assetPath = reader.read() as String;
    final thumbnailPath = reader.read() as String;
    final type = ClipType.values[reader.read() as int];
    final format = MediaFormat.values[reader.read() as int];
    final duration = reader.read() as double;
    final startTime = reader.read() as double;
    final endTime = reader.read() as double;
    final speed = reader.read() as double;
    final isMuted = reader.read() as bool;
    final metadata = Map<String, dynamic>.from(reader.read() as Map);
    final keyframes = (reader.read() as List).cast<KeyframeModel>();

    return ClipModel(
      id: id,
      assetPath: assetPath,
      thumbnailPath: thumbnailPath,
      type: type,
      format: format,
      duration: duration,
      startTime: startTime,
      endTime: endTime,
      speed: speed,
      isMuted: isMuted,
      metadata: metadata,
      keyframes: keyframes,
    );
  }

  @override
  void write(BinaryWriter writer, ClipModel obj) {
    writer.write(obj.id);
    writer.write(obj.assetPath);
    writer.write(obj.thumbnailPath);
    writer.write(ClipType.values.indexOf(obj.type));
    writer.write(MediaFormat.values.indexOf(obj.format));
    writer.write(obj.duration);
    writer.write(obj.startTime);
    writer.write(obj.endTime);
    writer.write(obj.speed);
    writer.write(obj.isMuted);
    writer.write(obj.metadata);
    writer.write(obj.keyframes);
  }
}

class KeyframeModelAdapter extends TypeAdapter<KeyframeModel> {
  @override
  final int typeId = 3;

  @override
  KeyframeModel read(BinaryReader reader) {
    return KeyframeModel(
      id: reader.read() as String,
      property: KeyframeProperty.values[reader.read() as int],
      time: reader.read() as double,
      value: reader.read() as double,
      curve: reader.read() as String,
    );
  }

  @override
  void write(BinaryWriter writer, KeyframeModel obj) {
    writer.write(obj.id);
    writer.write(KeyframeProperty.values.indexOf(obj.property));
    writer.write(obj.time);
    writer.write(obj.value);
    writer.write(obj.curve);
  }
}

class AudioClipModelAdapter extends TypeAdapter<AudioClipModel> {
  @override
  final int typeId = 4;

  @override
  AudioClipModel read(BinaryReader reader) {
    return AudioClipModel(
      id: reader.read() as String,
      assetPath: reader.read() as String,
      type: AudioType.values[reader.read() as int],
      duration: reader.read() as double,
      startTime: reader.read() as double,
      volume: reader.read() as double,
      isMuted: reader.read() as bool,
      isFadeIn: reader.read() as bool,
      isFadeOut: reader.read() as bool,
      fadeInDuration: reader.read() as double,
      fadeOutDuration: reader.read() as double,
      isOriginalMuted: reader.read() as bool,
      pitch: reader.read() as double,
      speed: reader.read() as double,
      keyframes: (reader.read() as List).cast<KeyframeModel>(),
    );
  }

  @override
  void write(BinaryWriter writer, AudioClipModel obj) {
    writer.write(obj.id);
    writer.write(obj.assetPath);
    writer.write(AudioType.values.indexOf(obj.type));
    writer.write(obj.duration);
    writer.write(obj.startTime);
    writer.write(obj.volume);
    writer.write(obj.isMuted);
    writer.write(obj.isFadeIn);
    writer.write(obj.isFadeOut);
    writer.write(obj.fadeInDuration);
    writer.write(obj.fadeOutDuration);
    writer.write(obj.isOriginalMuted);
    writer.write(obj.pitch);
    writer.write(obj.speed);
    writer.write(obj.keyframes);
  }
}

class TextLayerModelAdapter extends TypeAdapter<TextLayerModel> {
  @override
  final int typeId = 5;

  @override
  TextLayerModel read(BinaryReader reader) {
    return TextLayerModel(
      id: reader.read() as String,
      text: reader.read() as String,
      fontFamily: reader.read() as String,
      fontSize: reader.read() as double,
      color: Color(reader.read() as int),
      backgroundColor: Color(reader.read() as int),
      alignment: TextAlignType.values[reader.read() as int],
      isBold: reader.read() as bool,
      isItalic: reader.read() as bool,
      opacity: reader.read() as double,
      rotation: reader.read() as double,
      scaleX: reader.read() as double,
      scaleY: reader.read() as double,
      positionX: reader.read() as double,
      positionY: reader.read() as double,
      animationType: TextAnimationType.values[reader.read() as int],
      animationDuration: reader.read() as double,
      startOffset: reader.read() as double,
      keyframes: (reader.read() as List).cast<KeyframeModel>(),
      isBoldOutline: reader.read() as bool,
      outlineColor: Color(reader.read() as int),
      outlineWidth: reader.read() as double,
    );
  }

  @override
  void write(BinaryWriter writer, TextLayerModel obj) {
    writer.write(obj.id);
    writer.write(obj.text);
    writer.write(obj.fontFamily);
    writer.write(obj.fontSize);
    writer.write(obj.color.toARGB32());
    writer.write(obj.backgroundColor.toARGB32());
    writer.write(TextAlignType.values.indexOf(obj.alignment));
    writer.write(obj.isBold);
    writer.write(obj.isItalic);
    writer.write(obj.opacity);
    writer.write(obj.rotation);
    writer.write(obj.scaleX);
    writer.write(obj.scaleY);
    writer.write(obj.positionX);
    writer.write(obj.positionY);
    writer.write(TextAnimationType.values.indexOf(obj.animationType));
    writer.write(obj.animationDuration);
    writer.write(obj.startOffset);
    writer.write(obj.keyframes);
    writer.write(obj.isBoldOutline);
    writer.write(obj.outlineColor.toARGB32());
    writer.write(obj.outlineWidth);
  }
}

class StickerModelAdapter extends TypeAdapter<StickerModel> {
  @override
  final int typeId = 6;

  @override
  StickerModel read(BinaryReader reader) {
    return StickerModel(
      id: reader.read() as String,
      assetPath: reader.read() as String,
      type: StickerType.values[reader.read() as int],
      name: reader.read() as String,
      positionX: reader.read() as double,
      positionY: reader.read() as double,
      scaleX: reader.read() as double,
      scaleY: reader.read() as double,
      rotation: reader.read() as double,
      opacity: reader.read() as double,
      duration: reader.read() as double,
      startOffset: reader.read() as double,
      isAnimated: reader.read() as bool,
      keyframes: (reader.read() as List).cast<KeyframeModel>(),
      isLoop: reader.read() as bool,
    );
  }

  @override
  void write(BinaryWriter writer, StickerModel obj) {
    writer.write(obj.id);
    writer.write(obj.assetPath);
    writer.write(StickerType.values.indexOf(obj.type));
    writer.write(obj.name);
    writer.write(obj.positionX);
    writer.write(obj.positionY);
    writer.write(obj.scaleX);
    writer.write(obj.scaleY);
    writer.write(obj.rotation);
    writer.write(obj.opacity);
    writer.write(obj.duration);
    writer.write(obj.startOffset);
    writer.write(obj.isAnimated);
    writer.write(obj.keyframes);
    writer.write(obj.isLoop);
  }
}

class TransitionModelAdapter extends TypeAdapter<TransitionModel> {
  @override
  final int typeId = 7;

  @override
  TransitionModel read(BinaryReader reader) {
    return TransitionModel(
      id: reader.read() as String,
      type: TransitionType.values[reader.read() as int],
      duration: reader.read() as double,
      isReverse: reader.read() as bool,
    );
  }

  @override
  void write(BinaryWriter writer, TransitionModel obj) {
    writer.write(obj.id);
    writer.write(TransitionType.values.indexOf(obj.type));
    writer.write(obj.duration);
    writer.write(obj.isReverse);
  }
}

class FilterModelAdapter extends TypeAdapter<FilterModel> {
  @override
  final int typeId = 8;

  @override
  FilterModel read(BinaryReader reader) {
    return FilterModel(
      id: reader.read() as String,
      name: reader.read() as String,
      thumbnailAsset: reader.read() as String,
      category: FilterCategory.values[reader.read() as int],
      parameters: Map<String, double>.from(reader.read() as Map),
      isCustom: reader.read() as bool,
    );
  }

  @override
  void write(BinaryWriter writer, FilterModel obj) {
    writer.write(obj.id);
    writer.write(obj.name);
    writer.write(obj.thumbnailAsset);
    writer.write(FilterCategory.values.indexOf(obj.category));
    writer.write(obj.parameters);
    writer.write(obj.isCustom);
  }
}

class ExportSettingsModelAdapter extends TypeAdapter<ExportSettingsModel> {
  @override
  final int typeId = 9;

  @override
  ExportSettingsModel read(BinaryReader reader) {
    return ExportSettingsModel(
      width: reader.read() as int,
      height: reader.read() as int,
      fps: reader.read() as double,
      bitrate: reader.read() as int,
      codec: reader.read() as String,
      format: reader.read() as String,
      isHighQuality: reader.read() as bool,
      isExportAudio: reader.read() as bool,
      isIncludeWatermark: reader.read() as bool,
      watermarkText: reader.read() as String,
      outputPath: reader.read() as String,
    );
  }

  @override
  void write(BinaryWriter writer, ExportSettingsModel obj) {
    writer.write(obj.width);
    writer.write(obj.height);
    writer.write(obj.fps);
    writer.write(obj.bitrate);
    writer.write(obj.codec);
    writer.write(obj.format);
    writer.write(obj.isHighQuality);
    writer.write(obj.isExportAudio);
    writer.write(obj.isIncludeWatermark);
    writer.write(obj.watermarkText);
    writer.write(obj.outputPath);
  }
}
