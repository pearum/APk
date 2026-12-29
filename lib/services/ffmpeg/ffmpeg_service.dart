import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/models/export_settings_model.dart';
import '../../core/models/project_model.dart';

/// Real Android native media service backed by `MediaExtractor` / `MediaCodec` /
/// `MediaMuxer` via MethodChannel `com.capedit.capedit_pro/media`.
///
/// Replaces the old mock FFmpegService without needing discontinued
/// `ffmpeg_kit_flutter` native binaries.
class FFmpegService {
  static final FFmpegService _instance = FFmpegService._();
  factory FFmpegService() => _instance;
  FFmpegService._();

  static const MethodChannel _channel =
      MethodChannel('com.capedit.capedit_pro/media');

  final _progressController = StreamController<double>.broadcast();
  Stream<double> get progressStream => _progressController.stream;
  bool get isExecuting => false;

  Future<int> getVideoDurationMs(String videoPath) async {
    final res = await _channel.invokeMethod<int>('getVideoDurationMs', {
      'videoPath': videoPath,
    });
    return res ?? 0;
  }

  /// Extracts a compact audio track (`.m4a`) from [videoPath] for fast,
  /// free-tier uploads to Groq Whisper / Gemini.
  Future<String> extractAudio(String videoPath, String outputPath) async {
    final res = await _channel.invokeMethod<String>('extractAudioToM4a', {
      'videoPath': videoPath,
      'outputPath': outputPath,
    });
    if (res == null || res.isEmpty) {
      throw Exception('Audio extraction failed.');
    }
    return res;
  }

  /// Decodes an `.mp3` / `.m4a` / `.wav` file into raw 16-bit mono PCM bytes
  /// at [sampleRate] Hz.
  Future<Int16List> decodeAudioToPcm16(
    String inputPath, {
    int sampleRate = 24000,
  }) async {
    final tempDir = await getTemporaryDirectory();
    final pcmPath =
        '${tempDir.path}/dec_${DateTime.now().microsecondsSinceEpoch}.pcm';
    try {
      await _channel.invokeMethod<String>('decodeAudioToPcm16', {
        'inputPath': inputPath,
        'outputPcmPath': pcmPath,
        'sampleRate': sampleRate,
      });
      final file = File(pcmPath);
      if (!file.existsSync()) return Int16List(0);
      final bytes = await file.readAsBytes();
      final evenLen = bytes.length - (bytes.length % 2);
      return Int16List.view(
        bytes.buffer,
        bytes.offsetInBytes,
        evenLen ~/ 2,
      );
    } finally {
      try {
        final f = File(pcmPath);
        if (f.existsSync()) await f.delete();
      } catch (_) {}
    }
  }

  /// Assembles per-cue MP3 files onto an exact zero-drift timeline WAV file:
  ///  - Trims leading/trailing silence per cue
  ///  - Prevents cue overlap with smooth 25 ms fade-out
  ///  - Peak-normalizes to avoid clipping
  ///  - Verifies output contains audible speech (blocks silent exports!)
  Future<String> buildAlignedDubbingWav({
    required List<({double startTime, double endTime, String audioPath})> cues,
    required double totalDurationSeconds,
    int sampleRate = 24000,
    void Function(int done, int total)? onProgress,
  }) async {
    if (cues.isEmpty) {
      throw Exception('No generated Khmer audio cues to mix.');
    }

    final sorted = List.of(cues)
      ..sort((a, b) => a.startTime.compareTo(b.startTime));

    final maxCueEnd = sorted.fold<double>(
      0.0,
      (prev, c) => max(prev, c.endTime),
    );
    final totalSec = max(totalDurationSeconds, maxCueEnd + 0.5);
    final totalSamples = max(sampleRate, (totalSec * sampleRate).round());
    final master = Float32List(totalSamples);

    int peakAbs = 0;

    for (int i = 0; i < sorted.length; i++) {
      final cue = sorted[i];
      var samples = await decodeAudioToPcm16(
        cue.audioPath,
        sampleRate: sampleRate,
      );
      samples = _trimSilence(samples, sampleRate);
      if (samples.isEmpty) {
        onProgress?.call(i + 1, sorted.length);
        continue;
      }

      final startIdx = (cue.startTime * sampleRate).round().clamp(0, totalSamples - 1);
      final nextStartIdx = i + 1 < sorted.length
          ? (sorted[i + 1].startTime * sampleRate).round().clamp(startIdx + 1, totalSamples)
          : totalSamples;
      final availableLen = nextStartIdx - startIdx;

      int copyLen = min(samples.length, availableLen);
      final fadeLen = min(copyLen, (sampleRate * 0.025).round());

      for (int s = 0; s < copyLen; s++) {
        var val = samples[s] / 32768.0;
        // Fade out cleanly if trimmed at next cue boundary
        if (samples.length > availableLen && s >= copyLen - fadeLen && fadeLen > 1) {
          val *= (copyLen - s) / fadeLen;
        }
        final dst = startIdx + s;
        if (dst < totalSamples) {
          master[dst] += val;
          final absV = (master[dst].abs() * 32767).round();
          if (absV > peakAbs) peakAbs = absV;
        }
      }
      onProgress?.call(i + 1, sorted.length);
    }

    // Anti-silent guard (same safety check as TrabekPrey Kaggle Studio!)
    if (peakAbs < 350) {
      throw Exception(
        'សម្លេងខ្មែរដែលបង្កើតស្ងាត់សូន្យ (peak=$peakAbs) — ហាម Export!',
      );
    }

    // Soft normalize if clipping
    final peakFloat = peakAbs / 32767.0;
    final gain = peakFloat > 0.96 ? (0.94 / peakFloat) : 1.0;

    final pcmOut = Int16List(totalSamples);
    for (int i = 0; i < totalSamples; i++) {
      final v = (master[i] * gain * 32767.0).round().clamp(-32768, 32767);
      pcmOut[i] = v;
    }

    final docsDir = await getTemporaryDirectory();
    final wavPath =
        '${docsDir.path}/khmer_dub_${DateTime.now().millisecondsSinceEpoch}.wav';
    await _writeMonoWav(wavPath, pcmOut, sampleRate);
    return wavPath;
  }

  /// Losslessly copies the original video stream and replaces/mixes its audio
  /// with [dubWavPath] into a genuine playable `.mp4`.
  Future<String> addAudioToVideo(
    String videoPath,
    String dubWavPath,
    String outputPath, {
    double originalVolume = 0.12,
    double voiceVolume = 1.0,
  }) async {
    final res = await _channel.invokeMethod<String>('muxWavIntoVideo', {
      'videoPath': videoPath,
      'dubWavPath': dubWavPath,
      'outputPath': outputPath,
      'originalVolume': originalVolume,
      'voiceVolume': voiceVolume,
    });
    if (res == null || res.isEmpty) {
      throw Exception('Failed to mux dubbed video.');
    }
    return res;
  }

  /// Saves a finished `.mp4` into Android Gallery (`Movies/TrabekPreyDub`).
  Future<String> saveVideoToGallery(String filePath, String displayName) async {
    final res = await _channel.invokeMethod<String>('saveVideoToGallery', {
      'filePath': filePath,
      'displayName': displayName,
    });
    return res ?? filePath;
  }

  // Legacy stubs kept so unrelated screens compile cleanly
  Future<String> exportProject(
    ProjectModel project,
    ExportSettingsModel settings,
  ) async {
    throw UnimplementedError('Use DubbingScreen Export for dubbed MP4 export.');
  }

  Future<String> convertVideo(
    String inputPath,
    String outputPath, {
    double? speed,
  }) async =>
      inputPath;

  Future<String> applyFilter(
    String inputPath,
    String outputPath,
    String filter,
  ) async =>
      inputPath;

  Future<String> createThumbnail(
    String inputPath,
    String outputPath, {
    int timeMs = 1000,
  }) async =>
      outputPath;

  Future<bool> checkFFmpegAvailable() async => Platform.isAndroid;
  String getFFmpegVersion() => 'Android Native MediaCodec/MediaMuxer';

  // --------------------------------------------------------------------------
  // Audio Helpers
  // --------------------------------------------------------------------------

  Int16List _trimSilence(Int16List input, int sampleRate) {
    if (input.length < (sampleRate * 0.12).round()) return input;
    int maxAmp = 0;
    for (final s in input) {
      final a = s.abs();
      if (a > maxAmp) maxAmp = a;
    }
    if (maxAmp < 120) return input;
    final thresh = max(80, (maxAmp * 0.015).round());

    int first = 0;
    while (first < input.length && input[first].abs() < thresh) {
      first++;
    }
    int last = input.length - 1;
    while (last > first && input[last].abs() < thresh) {
      last--;
    }

    final pad = (sampleRate * 0.04).round();
    first = max(0, first - pad);
    last = min(input.length - 1, last + pad);
    if (last - first < (sampleRate * 0.08).round()) return input;
    return Int16List.sublistView(input, first, last + 1);
  }

  Future<void> _writeMonoWav(
    String path,
    Int16List samples,
    int sampleRate,
  ) async {
    final dataBytes = samples.length * 2;
    final header = ByteData(44);
    // "RIFF"
    header.setUint8(0, 0x52);
    header.setUint8(1, 0x49);
    header.setUint8(2, 0x46);
    header.setUint8(3, 0x46);
    header.setUint32(4, 36 + dataBytes, Endian.little);
    // "WAVE"
    header.setUint8(8, 0x57);
    header.setUint8(9, 0x41);
    header.setUint8(10, 0x56);
    header.setUint8(11, 0x45);
    // "fmt "
    header.setUint8(12, 0x66);
    header.setUint8(13, 0x6D);
    header.setUint8(14, 0x74);
    header.setUint8(15, 0x20);
    header.setUint32(16, 16, Endian.little); // PCM chunk size
    header.setUint16(20, 1, Endian.little); // PCM format
    header.setUint16(22, 1, Endian.little); // mono
    header.setUint32(24, sampleRate, Endian.little);
    header.setUint32(28, sampleRate * 2, Endian.little); // byte rate
    header.setUint16(32, 2, Endian.little); // block align
    header.setUint16(34, 16, Endian.little); // bits per sample
    // "data"
    header.setUint8(36, 0x64);
    header.setUint8(37, 0x61);
    header.setUint8(38, 0x74);
    header.setUint8(39, 0x61);
    header.setUint32(40, dataBytes, Endian.little);

    final file = File(path);
    await file.parent.create(recursive: true);
    final sink = file.openWrite();
    sink.add(header.buffer.asUint8List());
    sink.add(samples.buffer.asUint8List(samples.offsetInBytes, dataBytes));
    await sink.close();
  }
}

final ffmpegServiceProvider = Provider((ref) => FFmpegService());
