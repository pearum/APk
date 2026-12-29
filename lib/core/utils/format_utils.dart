import 'package:flutter/material.dart';
import 'package:path/path.dart' as path;

class FormatUtils {
  FormatUtils._();

  static const supportedVideoFormats = [
    'mp4',
    'mov',
    'mkv',
    'avi',
    'wmv',
    'flv',
    'webm'
  ];
  static const supportedImageFormats = [
    'jpg',
    'jpeg',
    'png',
    'gif',
    'bmp',
    'webp'
  ];
  static const supportedAudioFormats = [
    'mp3',
    'wav',
    'aac',
    'm4a',
    'ogg',
    'wma'
  ];
  static const allSupportedFormats = [
    ...supportedVideoFormats,
    ...supportedImageFormats,
    ...supportedAudioFormats
  ];

  static bool isVideoFormat(String extension) =>
      supportedVideoFormats.contains(extension.toLowerCase());
  static bool isImageFormat(String extension) =>
      supportedImageFormats.contains(extension.toLowerCase());
  static bool isAudioFormat(String extension) =>
      supportedAudioFormats.contains(extension.toLowerCase());

  static MediaType getMediaType(String filePath) {
    final ext = path.extension(filePath).toLowerCase().replaceAll('.', '');
    if (isVideoFormat(ext)) return MediaType.video;
    if (isImageFormat(ext)) return MediaType.image;
    if (isAudioFormat(ext)) return MediaType.audio;
    return MediaType.unknown;
  }

  static String formatDuration(double seconds) {
    final int totalSeconds = seconds.round();
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$secs';
  }

  static String formatDurationDetailed(double seconds) {
    final int totalSeconds = seconds.round();
    final hours = (totalSeconds ~/ 3600).toString().padLeft(2, '0');
    final minutes = ((totalSeconds % 3600) ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$secs';
  }

  static String formatTimecode(double seconds) {
    final int totalSeconds = seconds.round();
    final hours = (totalSeconds ~/ 3600).toString().padLeft(2, '0');
    final minutes = ((totalSeconds % 3600) ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$secs';
  }

  static String formatBitrate(int bitsPerSecond) {
    if (bitsPerSecond >= 1000000000)
      return '${(bitsPerSecond / 1000000000).toStringAsFixed(1)} Gbps';
    if (bitsPerSecond >= 1000000)
      return '${(bitsPerSecond / 1000000).toStringAsFixed(1)} Mbps';
    if (bitsPerSecond >= 1000)
      return '${(bitsPerSecond / 1000).toStringAsFixed(0)} kbps';
    return '$bitsPerSecond bps';
  }

  static double parseSpeedLabel(String label) {
    switch (label) {
      case '0.1x':
        return 0.1;
      case '0.25x':
        return 0.25;
      case '0.5x':
        return 0.5;
      case '1x':
        return 1.0;
      case '1.5x':
        return 1.5;
      case '2x':
        return 2.0;
      case '3x':
        return 3.0;
      case '4x':
        return 4.0;
      case '5x':
        return 5.0;
      case '8x':
        return 8.0;
      case '10x':
        return 10.0;
      default:
        return 1.0;
    }
  }
}

enum MediaType { video, image, audio, unknown }
