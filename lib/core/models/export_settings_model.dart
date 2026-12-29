import 'package:equatable/equatable.dart';

class ExportSettingsModel extends Equatable {
  final int width;
  final int height;
  final double fps;
  final int bitrate;
  final String codec;
  final String format;
  final bool isHighQuality;
  final bool isExportAudio;
  final bool isIncludeWatermark;
  final String watermarkText;
  final String outputPath;

  const ExportSettingsModel({
    this.width = 1920,
    this.height = 1080,
    this.fps = 30.0,
    this.bitrate = 8000000,
    this.codec = 'libx264',
    this.format = 'mp4',
    this.isHighQuality = true,
    this.isExportAudio = true,
    this.isIncludeWatermark = false,
    this.watermarkText = '',
    this.outputPath = '',
  });

  ExportSettingsModel copyWith({
    int? width,
    int? height,
    double? fps,
    int? bitrate,
    String? codec,
    String? format,
    bool? isHighQuality,
    bool? isExportAudio,
    bool? isIncludeWatermark,
    String? watermarkText,
    String? outputPath,
  }) {
    return ExportSettingsModel(
      width: width ?? this.width,
      height: height ?? this.height,
      fps: fps ?? this.fps,
      bitrate: bitrate ?? this.bitrate,
      codec: codec ?? this.codec,
      format: format ?? this.format,
      isHighQuality: isHighQuality ?? this.isHighQuality,
      isExportAudio: isExportAudio ?? this.isExportAudio,
      isIncludeWatermark: isIncludeWatermark ?? this.isIncludeWatermark,
      watermarkText: watermarkText ?? this.watermarkText,
      outputPath: outputPath ?? this.outputPath,
    );
  }

  String get bitrateLabel {
    if (bitrate >= 10000000) return '${(bitrate / 1000000).toStringAsFixed(1)} Mbps';
    return '${(bitrate / 1000).toStringAsFixed(0)} kbps';
  }

  @override
  List<Object?> get props => [width, height, bitrate];
}
