import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/khmer_text_utils.dart';
import 'edge_tts_service.dart';

/// Unified Khmer TTS facade backed by REAL Microsoft Edge Neural voices:
///  - ONLY `km-KH-PisethNeural` (+0Hz)
///  - ONLY `km-KH-SreymomNeural` (+0Hz)
///
/// Zero placeholder text files! Zero paid API keys!
class TTSService {
  static final TTSService _instance = TTSService._();
  factory TTSService() => _instance;
  TTSService._();

  final AudioPlayer _previewPlayer = AudioPlayer();
  bool _isInitialized = true;

  Future<void> initialize() async {
    _isInitialized = true;
  }

  bool get isInitialized => _isInitialized;

  /// Edge-TTS cloud neural Khmer voices work on EVERY Android phone with internet.
  Future<bool> isKhmerSupported() async => true;

  /// Generates a real MP3 preview with Piseth or Sreymom and plays it live.
  Future<void> speakKhmer(
    String text, {
    String voiceId = AppConstants.voiceSreymomId,
  }) async {
    final tempDir = await getTemporaryDirectory();
    final previewPath =
        '${tempDir.path}/tp_preview_${DateTime.now().millisecondsSinceEpoch}.mp3';
    final path = await EdgeTtsService().synthesizeToFile(
      text: text,
      voiceId: voiceId,
      outputPath: previewPath,
    );
    await _previewPlayer.stop();
    await _previewPlayer.play(DeviceFileSource(path));
  }

  /// Plays any synthesized local `.mp3` or `.wav` audio file.
  Future<void> playAudioFile(String filePath, {double volume = 1.0}) async {
    await _previewPlayer.stop();
    await _previewPlayer.setVolume(volume.clamp(0.0, 1.0));
    await _previewPlayer.play(DeviceFileSource(filePath));
  }

  Future<void> stop() async {
    await _previewPlayer.stop();
  }

  /// Generates one real MP3 file per cue using Piseth/Sreymom (`+0Hz`).
  Future<List<String>> generateCueAudioFiles({
    required List<({String text, String speakerTag, double startTime, double endTime})>
        cues,
    String defaultGender = 'auto',
    bool Function()? isCancelled,
    void Function(int current, int total)? onProgress,
  }) async {
    final tempDir = await getTemporaryDirectory();
    final batchDir = Directory(
      '${tempDir.path}/tp_tts_${DateTime.now().millisecondsSinceEpoch}',
    );
    await batchDir.create(recursive: true);

    final jobs = <({String text, String voiceId, String rate, String outputPath})>[];
    for (int i = 0; i < cues.length; i++) {
      final cue = cues[i];
      final voiceId = KhmerTextUtils.resolveAiVoice(
        cue.speakerTag,
        defaultGender: defaultGender,
      );
      final slotSec = (cue.endTime - cue.startTime).clamp(0.5, 60.0);
      final rate = KhmerTextUtils.computeNaturalRate(cue.text, slotSec);
      jobs.add((
        text: cue.text,
        voiceId: voiceId,
        rate: rate,
        outputPath: '${batchDir.path}/cue_${i.toString().padLeft(4, '0')}.mp3',
      ));
    }

    return EdgeTtsService().synthesizeBatch(
      jobs: jobs,
      concurrency: 3,
      isCancelled: isCancelled,
      onProgress: onProgress,
    );
  }

  /// Legacy helper — returns the 2 supported pure Khmer AI voices.
  Future<List<Map<String, String>>> getVoices() async => const [
        {
          'id': AppConstants.voicePisethId,
          'name': AppConstants.voicePisethLabel,
          'gender': 'male',
        },
        {
          'id': AppConstants.voiceSreymomId,
          'name': AppConstants.voiceSreymomLabel,
          'gender': 'female',
        },
      ];
}
