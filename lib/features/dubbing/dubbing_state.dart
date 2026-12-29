import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/khmer_text_utils.dart';
import '../../services/ai/free_ai_service.dart';
import '../../services/ffmpeg/ffmpeg_service.dart';
import '../../services/gemini/gemini_service.dart';
import '../../services/storage/app_preferences.dart';
import '../../services/tts/tts.dart';

/// Tabs shown under the video preview in the dubbing screen.
enum DubbingTab { transcript, translation, voice, notes }

/// What the pipeline is currently running (if anything).
enum DubbingJob { none, transcribe, voice, preview, export }

/// A single line of dialogue with strict Piseth/Sreymom speaker mapping.
class TranscriptSegment {
  final double startTime;
  final double endTime;
  final String text;
  final String? translation;
  /// `'ប្រុសពេញវ័យ'` (Piseth) or `'ស្រីពេញវ័យ'` (Sreymom).
  final String speakerTag;
  /// Locked pure voice ID: `km-KH-PisethNeural` or `km-KH-SreymomNeural`.
  final String voiceId;
  final bool needsReview;

  const TranscriptSegment({
    required this.startTime,
    required this.endTime,
    required this.text,
    this.translation,
    this.speakerTag = 'ស្រីពេញវ័យ',
    this.voiceId = AppConstants.voiceSreymomId,
    this.needsReview = false,
  });

  TranscriptSegment copyWith({
    String? text,
    String? translation,
    String? speakerTag,
    String? voiceId,
    bool? needsReview,
  }) =>
      TranscriptSegment(
        startTime: startTime,
        endTime: endTime,
        text: text ?? this.text,
        translation: translation ?? this.translation,
        speakerTag: speakerTag ?? this.speakerTag,
        voiceId: voiceId ?? this.voiceId,
        needsReview: needsReview ?? this.needsReview,
      );
}

class DubbingState {
  final String? videoPath;
  final double videoDuration;
  final DubbingTab activeTab;
  final bool isProcessing;
  final DubbingJob activeJob;
  final double progress;
  final String statusMessage;
  final bool isMusicReplaced;
  final List<TranscriptSegment> segments;
  final String notes;
  final String? error;
  final bool isVoiceReady;
  /// `'auto'` (Piseth + Sreymom), `'male'` (Piseth only), `'female'` (Sreymom only).
  final String voiceMode;
  final String targetLanguage;
  final String activeProviderLabel;
  final int batchIndex;
  final int batchCount;
  final bool isOriginalAudioMuted;
  final double originalAudioVolume;
  final double voiceVolume;
  final String? khmerTtsAudioPath;
  final String? exportedVideoPath;
  final String? exportedGalleryUri;
  final bool isPreviewPlaying;

  const DubbingState({
    this.videoPath,
    this.videoDuration = 0,
    this.activeTab = DubbingTab.transcript,
    this.isProcessing = false,
    this.activeJob = DubbingJob.none,
    this.progress = 0,
    this.statusMessage = '',
    this.isMusicReplaced = false,
    this.segments = const [],
    this.notes = '',
    this.error,
    this.isVoiceReady = false,
    this.voiceMode = 'auto',
    this.targetLanguage = 'Khmer',
    this.activeProviderLabel = '',
    this.batchIndex = 0,
    this.batchCount = 0,
    this.isOriginalAudioMuted = false,
    this.originalAudioVolume = 0.12,
    this.voiceVolume = 1.0,
    this.khmerTtsAudioPath,
    this.exportedVideoPath,
    this.exportedGalleryUri,
    this.isPreviewPlaying = false,
  });

  DubbingState copyWith({
    String? videoPath,
    double? videoDuration,
    DubbingTab? activeTab,
    bool? isProcessing,
    DubbingJob? activeJob,
    double? progress,
    String? statusMessage,
    bool? isMusicReplaced,
    List<TranscriptSegment>? segments,
    String? notes,
    String? error,
    bool clearError = false,
    bool? isVoiceReady,
    String? voiceMode,
    String? targetLanguage,
    String? activeProviderLabel,
    int? batchIndex,
    int? batchCount,
    bool? isOriginalAudioMuted,
    double? originalAudioVolume,
    double? voiceVolume,
    String? khmerTtsAudioPath,
    bool clearTtsPath = false,
    String? exportedVideoPath,
    bool clearExportPath = false,
    String? exportedGalleryUri,
    bool? isPreviewPlaying,
  }) {
    return DubbingState(
      videoPath: videoPath ?? this.videoPath,
      videoDuration: videoDuration ?? this.videoDuration,
      activeTab: activeTab ?? this.activeTab,
      isProcessing: isProcessing ?? this.isProcessing,
      activeJob: activeJob ?? this.activeJob,
      progress: progress ?? this.progress,
      statusMessage: statusMessage ?? this.statusMessage,
      isMusicReplaced: isMusicReplaced ?? this.isMusicReplaced,
      segments: segments ?? this.segments,
      notes: notes ?? this.notes,
      error: clearError ? null : (error ?? this.error),
      isVoiceReady: isVoiceReady ?? this.isVoiceReady,
      voiceMode: voiceMode ?? this.voiceMode,
      targetLanguage: targetLanguage ?? this.targetLanguage,
      activeProviderLabel: activeProviderLabel ?? this.activeProviderLabel,
      batchIndex: batchIndex ?? this.batchIndex,
      batchCount: batchCount ?? this.batchCount,
      isOriginalAudioMuted: isOriginalAudioMuted ?? this.isOriginalAudioMuted,
      originalAudioVolume: originalAudioVolume ?? this.originalAudioVolume,
      voiceVolume: voiceVolume ?? this.voiceVolume,
      khmerTtsAudioPath:
          clearTtsPath ? null : (khmerTtsAudioPath ?? this.khmerTtsAudioPath),
      exportedVideoPath:
          clearExportPath ? null : (exportedVideoPath ?? this.exportedVideoPath),
      exportedGalleryUri:
          clearExportPath ? null : (exportedGalleryUri ?? this.exportedGalleryUri),
      isPreviewPlaying: isPreviewPlaying ?? this.isPreviewPlaying,
    );
  }

  bool get hasVideo => videoPath != null && videoPath!.isNotEmpty;
  bool get hasTranscript => segments.isNotEmpty;
  bool get hasTranslations =>
      segments.any((s) => (s.translation ?? '').trim().isNotEmpty);
  bool get canTranscribe => hasVideo && !isProcessing;
  bool get canGenerateVoice => hasVideo && hasTranslations && !isProcessing;
  bool get canPreview => hasVideo && isVoiceReady && !isProcessing;
  bool get canExport => hasVideo && isVoiceReady && !isProcessing;
}

class _ProcessCancelled implements Exception {
  const _ProcessCancelled();
}

/// Real free-API Android dubbing pipeline ported from TrabekPrey_Kaggle_Full_AI.ipynb:
///  1. Extract compact audio track via Android native MediaExtractor/MediaCodec
///  2. STT: Groq Free Whisper large-v3 OR Gemini Free (gemini-2.5-flash)
///  3. Translate: Gemini Free / Groq Free LLM / Google Translate Free (story-aware Khmer + speaker tags)
///  4. AI Speech: Pure Edge-TTS (ONLY Piseth `km-KH-PisethNeural` & Sreymom `km-KH-SreymomNeural`, `+0Hz`)
///  5. Export: Lossless video stream copy + mixed Khmer AAC audio -> MP4 saved to Phone Gallery
class DubbingNotifier extends StateNotifier<DubbingState> {
  DubbingNotifier()
      : super(
          DubbingState(
            voiceMode: AppPreferences.instance.voiceMode,
            originalAudioVolume: AppPreferences.instance.originalVolume,
            voiceVolume: AppPreferences.instance.voiceVolume,
          ),
        );

  bool _cancelRequested = false;

  void setVideo(String path, double durationSeconds) {
    final prefs = AppPreferences.instance;
    state = state.copyWith(
      videoPath: path,
      videoDuration: durationSeconds,
      segments: const [],
      clearError: true,
      isVoiceReady: false,
      isMusicReplaced: false,
      progress: 0,
      statusMessage: '',
      activeTab: DubbingTab.transcript,
      voiceMode: prefs.voiceMode,
      isOriginalAudioMuted: false,
      originalAudioVolume: prefs.originalVolume,
      voiceVolume: prefs.voiceVolume,
      clearTtsPath: true,
      clearExportPath: true,
      isPreviewPlaying: false,
    );
  }

  void setActiveTab(DubbingTab tab) {
    state = state.copyWith(activeTab: tab);
  }

  Future<void> setVoiceMode(String mode) async {
    await AppPreferences.instance.setVoiceMode(mode);
    final updated = state.segments.map((s) {
      final voiceId = mode == 'auto'
          ? s.voiceId
          : KhmerTextUtils.resolveAiVoice('', defaultGender: mode);
      return s.copyWith(
        voiceId: voiceId,
        speakerTag: KhmerTextUtils.speakerTagForVoice(voiceId),
      );
    }).toList();
    state = state.copyWith(
      voiceMode: mode,
      segments: updated,
      isVoiceReady: false,
      clearTtsPath: true,
      clearExportPath: true,
    );
  }

  void setTargetLanguage(String language) {
    state = state.copyWith(targetLanguage: language);
  }

  void updateNotes(String notes) {
    state = state.copyWith(notes: notes);
  }

  void updateSegmentText(int index, String newText) {
    if (index < 0 || index >= state.segments.length) return;
    final trimmed = newText.trim();
    if (trimmed.isEmpty) return;
    final list = List<TranscriptSegment>.from(state.segments);
    list[index] = list[index].copyWith(text: trimmed, needsReview: false);
    state = state.copyWith(segments: list);
  }

  void updateSegmentTranslation(int index, String newTranslation) {
    if (index < 0 || index >= state.segments.length) return;
    final trimmed = newTranslation.trim();
    final list = List<TranscriptSegment>.from(state.segments);
    list[index] = list[index].copyWith(
      translation: trimmed,
      needsReview: false,
    );
    state = state.copyWith(
      segments: list,
      isVoiceReady: false,
      clearTtsPath: true,
      clearExportPath: true,
    );
  }

  /// Flips one dialogue line manually between Piseth (`male`) and Sreymom (`female`).
  void toggleSegmentVoice(int index) {
    if (index < 0 || index >= state.segments.length) return;
    final list = List<TranscriptSegment>.from(state.segments);
    final current = list[index];
    final nextIsMale = !KhmerTextUtils.isMaleVoice(current.voiceId);
    final nextVoice =
        nextIsMale ? AppConstants.voicePisethId : AppConstants.voiceSreymomId;
    list[index] = current.copyWith(
      voiceId: nextVoice,
      speakerTag: KhmerTextUtils.speakerTagForVoice(nextVoice),
    );
    state = state.copyWith(
      segments: list,
      isVoiceReady: false,
      clearTtsPath: true,
      clearExportPath: true,
    );
  }

  void markSegmentReviewed(int index) {
    if (index < 0 || index >= state.segments.length) return;
    final list = List<TranscriptSegment>.from(state.segments);
    list[index] = list[index].copyWith(needsReview: false);
    state = state.copyWith(segments: list);
  }

  void setOriginalAudioMuted(bool muted) {
    state = state.copyWith(isOriginalAudioMuted: muted, clearExportPath: true);
  }

  Future<void> setOriginalAudioVolume(double volume) async {
    final clamped = volume.clamp(0.0, 1.0);
    await AppPreferences.instance.setOriginalVolume(clamped);
    state = state.copyWith(
      originalAudioVolume: clamped,
      clearExportPath: true,
    );
  }

  Future<void> setVoiceVolume(double volume) async {
    final clamped = volume.clamp(0.2, 1.5);
    await AppPreferences.instance.setVoiceVolume(clamped);
    state = state.copyWith(voiceVolume: clamped, clearExportPath: true);
  }

  // --------------------------------------------------------------------------
  // Step 1 + 2: Extract Audio -> Free STT -> Story-Aware Khmer Translation
  // --------------------------------------------------------------------------

  Future<void> startTranscription() async {
    if (!state.canTranscribe) return;
    _cancelRequested = false;

    final prefs = AppPreferences.instance;
    final language = state.targetLanguage;
    final groqKey = prefs.groqApiKey;
    final geminiKey = prefs.geminiApiKey;

    if (groqKey.isEmpty && geminiKey.isEmpty) {
      _onFailed(
        'សូមបញ្ចូល Free API Key (Groq ឬ Gemini) នៅក្នុង Settings (រូបកូនសោ 🔑) ជាមុនសិន!',
      );
      return;
    }

    state = state.copyWith(
      isProcessing: true,
      activeJob: DubbingJob.transcribe,
      clearError: true,
      isVoiceReady: false,
      clearTtsPath: true,
      clearExportPath: true,
      progress: 0.05,
      statusMessage: '🎧 កំពុងបំបែកសម្លេងពីវីដេអូ (Extract Audio)...',
    );

    String? tempAudioPath;
    try {
      // 1. Extract tiny audio track so large MP4s upload quickly on free tiers
      final tempDir = await getTemporaryDirectory();
      tempAudioPath =
          '${tempDir.path}/tp_audio_${DateTime.now().millisecondsSinceEpoch}.m4a';
      String mediaForStt = state.videoPath!;
      try {
        await FFmpegService().extractAudio(state.videoPath!, tempAudioPath);
        if (File(tempAudioPath).existsSync() &&
            File(tempAudioPath).lengthSync() > 1024) {
          mediaForStt = tempAudioPath;
        }
      } catch (_) {
        // Fallback to original file if extraction fails
        mediaForStt = state.videoPath!;
      }

      _ensureActive();

      // 2. Choose Free STT Provider
      final sttPref = prefs.sttProvider;
      final useGroq = (sttPref == 'groq' && groqKey.isNotEmpty) ||
          (sttPref == 'auto' && groqKey.isNotEmpty) ||
          (sttPref == 'gemini' && geminiKey.isEmpty && groqKey.isNotEmpty);

      List<CaptionResult> captions;
      String sttLabel;

      if (useGroq) {
        sttLabel = 'Groq Whisper large-v3';
        state = state.copyWith(
          progress: 0.2,
          statusMessage: '📝 កំពុងបំប្លែងសម្លេងជាអក្សរ ($sttLabel)...',
          activeProviderLabel: sttLabel,
        );
        captions = await FreeAiService().transcribeWithGroqWhisper(
          audioPath: mediaForStt,
          apiKey: groqKey,
        );
      } else {
        sttLabel = 'Gemini Free STT';
        state = state.copyWith(
          progress: 0.2,
          statusMessage: '📝 កំពុងបំប្លែងសម្លេងជាអក្សរ ($sttLabel)...',
          activeProviderLabel: sttLabel,
        );
        GeminiService().initialize(geminiKey);
        captions = await GeminiService().transcribeVideo(mediaForStt);
      }

      _ensureActive();

      // Show transcript immediately while translating
      final initialSegments = captions.map((c) {
        final voiceId = KhmerTextUtils.resolveAiVoice(
          c.speakerTag,
          defaultGender: state.voiceMode,
        );
        return TranscriptSegment(
          startTime: c.startTime,
          endTime: c.endTime,
          text: c.text,
          speakerTag: c.speakerTag.isNotEmpty
              ? c.speakerTag
              : KhmerTextUtils.speakerTagForVoice(voiceId),
          voiceId: voiceId,
        );
      }).toList();

      state = state.copyWith(
        segments: initialSegments,
        progress: 0.55,
        statusMessage: '🌐 កំពុងបកប្រែជាភាសា$language តាមសាច់រឿង...',
      );

      // 3. Translate with story-aware free provider + speaker gender tagging
      final translated = await _runTranslation(
        captions: captions,
        targetLanguage: language,
      );
      _ensureActive();

      final finalSegments = <TranscriptSegment>[];
      for (int i = 0; i < captions.length; i++) {
        final c = captions[i];
        final tr = i < translated.length
            ? translated[i]
            : TranslatedLine(text: c.text, speakerTag: c.speakerTag);
        final resolvedTag = tr.speakerTag.isNotEmpty
            ? tr.speakerTag
            : c.speakerTag;
        final voiceId = KhmerTextUtils.resolveAiVoice(
          resolvedTag,
          defaultGender: state.voiceMode,
        );
        finalSegments.add(
          TranscriptSegment(
            startTime: c.startTime,
            endTime: c.endTime,
            text: c.text,
            translation: tr.text,
            speakerTag: KhmerTextUtils.speakerTagForVoice(voiceId),
            voiceId: voiceId,
          ),
        );
      }

      state = state.copyWith(
        segments: finalSegments,
        isProcessing: false,
        activeJob: DubbingJob.none,
        progress: 1.0,
        activeTab: DubbingTab.translation,
        statusMessage:
            'រួចរាល់! ${finalSegments.length} ឃ្លា ($sttLabel → ${state.activeProviderLabel})',
      );
    } on _ProcessCancelled {
      _onStopped();
    } catch (e) {
      _onFailed('Transcription failed: $e');
    } finally {
      if (tempAudioPath != null) {
        try {
          final f = File(tempAudioPath);
          if (f.existsSync()) await f.delete();
        } catch (_) {}
      }
    }
  }

  Future<void> translateTranscript(String language) async {
    if (state.isProcessing || !state.hasTranscript) return;
    _cancelRequested = false;
    state = state.copyWith(
      isProcessing: true,
      activeJob: DubbingJob.transcribe,
      targetLanguage: language,
      clearError: true,
      isVoiceReady: false,
      clearTtsPath: true,
      clearExportPath: true,
      progress: 0.1,
      statusMessage: '🌐 កំពុងបកប្រែជាភាសា$language...',
    );

    try {
      final captions = state.segments
          .map(
            (s) => CaptionResult(
              text: s.text,
              startTime: s.startTime,
              endTime: s.endTime,
              speakerTag: s.speakerTag,
            ),
          )
          .toList();

      final translated = await _runTranslation(
        captions: captions,
        targetLanguage: language,
      );
      _ensureActive();

      final updated = <TranscriptSegment>[];
      for (int i = 0; i < state.segments.length; i++) {
        final s = state.segments[i];
        final tr = i < translated.length ? translated[i] : null;
        final tag = (tr != null && tr.speakerTag.isNotEmpty)
            ? tr.speakerTag
            : s.speakerTag;
        final voiceId = KhmerTextUtils.resolveAiVoice(
          tag,
          defaultGender: state.voiceMode,
        );
        updated.add(
          s.copyWith(
            translation: tr?.text ?? s.translation,
            speakerTag: KhmerTextUtils.speakerTagForVoice(voiceId),
            voiceId: voiceId,
          ),
        );
      }

      state = state.copyWith(
        segments: updated,
        isProcessing: false,
        activeJob: DubbingJob.none,
        progress: 1.0,
        statusMessage: 'បកប្រែរួចរាល់ (${state.activeProviderLabel})',
      );
    } on _ProcessCancelled {
      _onStopped();
    } catch (e) {
      _onFailed('Translation failed: $e');
    }
  }

  Future<List<TranslatedLine>> _runTranslation({
    required List<CaptionResult> captions,
    required String targetLanguage,
  }) async {
    final prefs = AppPreferences.instance;
    final trPref = prefs.translationProvider;
    final geminiKey = prefs.geminiApiKey;
    final groqKey = prefs.groqApiKey;

    String chosen = trPref;
    if (chosen == 'auto') {
      if (geminiKey.isNotEmpty) {
        chosen = 'gemini';
      } else if (groqKey.isNotEmpty) {
        chosen = 'groq';
      } else {
        chosen = 'google';
      }
    } else if (chosen == 'gemini' && geminiKey.isEmpty) {
      chosen = groqKey.isNotEmpty ? 'groq' : 'google';
    } else if (chosen == 'groq' && groqKey.isEmpty) {
      chosen = geminiKey.isNotEmpty ? 'gemini' : 'google';
    }

    if (chosen == 'gemini') {
      GeminiService().initialize(geminiKey);
      state = state.copyWith(activeProviderLabel: 'Gemini Free');
      return GeminiService().translateSegmentsBatched(
        segments: captions,
        targetLanguage: targetLanguage,
        onProgress: (done, total) {
          state = state.copyWith(
            statusMessage: '🌐 Gemini បកប្រែ batch $done/$total...',
            progress: 0.55 + 0.40 * (done / total),
            batchIndex: done,
            batchCount: total,
          );
        },
      );
    } else if (chosen == 'groq') {
      state = state.copyWith(activeProviderLabel: 'Groq Free LLM');
      return FreeAiService().translateWithGroqBatched(
        segments: captions,
        targetLanguage: targetLanguage,
        apiKey: groqKey,
        onProgress: (done, total) {
          state = state.copyWith(
            statusMessage: '🌐 Groq បកប្រែ batch $done/$total...',
            progress: 0.55 + 0.40 * (done / total),
            batchIndex: done,
            batchCount: total,
          );
        },
      );
    } else {
      state = state.copyWith(activeProviderLabel: 'Google Free');
      return FreeAiService().translateWithGoogleFreeBatched(
        segments: captions,
        targetLanguage: targetLanguage,
        onProgress: (done, total) {
          state = state.copyWith(
            statusMessage: '🌐 Google Free បកប្រែ $done/$total...',
            progress: 0.55 + 0.40 * (done / total),
            batchIndex: done,
            batchCount: total,
          );
        },
      );
    }
  }

  // --------------------------------------------------------------------------
  // Step 3: Real Edge-TTS (ONLY Piseth & Sreymom +0Hz) + Timeline WAV Mix
  // --------------------------------------------------------------------------

  Future<void> generateVoice() async {
    if (!state.canGenerateVoice) return;
    _cancelRequested = false;
    state = state.copyWith(
      isProcessing: true,
      activeJob: DubbingJob.voice,
      clearError: true,
      clearExportPath: true,
      progress: 0.05,
      statusMessage: '🎙️ កំពុងរៀបចំសម្លេង ពិសិដ្ឋ & ស្រីមុំ (Edge-TTS)...',
    );

    try {
      final validSegments = state.segments
          .where((s) => (s.translation ?? '').trim().isNotEmpty)
          .toList();
      if (validSegments.isEmpty) {
        throw Exception('មិនទាន់មានអក្សរខ្មែរសម្រាប់បង្កើតសម្លេងទេ។');
      }

      final cues = validSegments
          .map(
            (s) => (
              text: s.translation!.trim(),
              speakerTag: s.voiceId,
              startTime: s.startTime,
              endTime: s.endTime,
            ),
          )
          .toList();

      final mp3Paths = await TTSService().generateCueAudioFiles(
        cues: cues,
        defaultGender: state.voiceMode,
        isCancelled: () => _cancelRequested,
        onProgress: (done, total) {
          if (!_cancelRequested) {
            state = state.copyWith(
              progress: 0.05 + 0.65 * (done / total),
              statusMessage: '🤖 កំពុងបង្កើតសម្លេង AI $done/$total ឃ្លា...',
            );
          }
        },
      );

      _ensureActive();
      state = state.copyWith(
        progress: 0.72,
        statusMessage: '🎚️ កំពុងតម្រៀបសម្លេងឱ្យត្រូវតាមនាទីវីដេអូ...',
      );

      final mixInputs = <({double startTime, double endTime, String audioPath})>[];
      for (int i = 0; i < validSegments.length && i < mp3Paths.length; i++) {
        if (mp3Paths[i].isNotEmpty) {
          mixInputs.add((
            startTime: validSegments[i].startTime,
            endTime: validSegments[i].endTime,
            audioPath: mp3Paths[i],
          ));
        }
      }

      final wavPath = await FFmpegService().buildAlignedDubbingWav(
        cues: mixInputs,
        totalDurationSeconds: state.videoDuration,
        onProgress: (done, total) {
          if (!_cancelRequested) {
            state = state.copyWith(
              progress: 0.72 + 0.25 * (done / total),
              statusMessage: '🎚️ កំពុងផ្គុំសម្លេង $done/$total ឃ្លា...',
            );
          }
        },
      );

      _ensureActive();
      state = state.copyWith(
        isProcessing: false,
        activeJob: DubbingJob.none,
        isVoiceReady: true,
        isMusicReplaced: true,
        progress: 1.0,
        khmerTtsAudioPath: wavPath,
        activeTab: DubbingTab.voice,
        statusMessage: '✅ សម្លេង ពិសិដ្ឋ/ស្រីមុំ រួចរាល់! អាច Preview ឬ Export MP4 បាន',
      );
    } on _ProcessCancelled {
      _onStopped();
    } catch (e) {
      _onFailed('Voice generation failed: $e');
    }
  }

  // --------------------------------------------------------------------------
  // Step 4: Preview & Real Export MP4 (Lossless Video + Mixed Khmer Audio)
  // --------------------------------------------------------------------------

  Future<void> playSingleCuePreview(TranscriptSegment seg) async {
    final text = (seg.translation ?? '').trim().isNotEmpty
        ? seg.translation!.trim()
        : seg.text;
    if (text.isEmpty) return;
    try {
      await TTSService().speakKhmer(text, voiceId: seg.voiceId);
    } catch (e) {
      state = state.copyWith(error: 'Preview error: $e');
    }
  }

  Future<void> stopPreview() async {
    await TTSService().stop();
    state = state.copyWith(isPreviewPlaying: false);
  }

  Future<void> previewDubbing() async {
    if (!state.canPreview || state.khmerTtsAudioPath == null) return;
    state = state.copyWith(
      isPreviewPlaying: true,
      clearError: true,
      statusMessage: '▶️ កំពុងចាក់សម្លេងខ្មែរ Preview...',
    );
    try {
      await TTSService().playAudioFile(
        state.khmerTtsAudioPath!,
        volume: state.voiceVolume.clamp(0.1, 1.0),
      );
    } catch (e) {
      state = state.copyWith(
        isPreviewPlaying: false,
        error: 'Preview failed: $e',
      );
    }
  }

  Future<String?> exportDubbedVideo() async {
    if (!state.canExport || state.khmerTtsAudioPath == null) return null;
    _cancelRequested = false;

    state = state.copyWith(
      isProcessing: true,
      activeJob: DubbingJob.export,
      clearError: true,
      progress: 0.25,
      statusMessage: '🎬 កំពុងបញ្ចូលសម្លេងខ្មែរទៅក្នុងវីដេអូ MP4...',
    );

    try {
      final tempDir = await getTemporaryDirectory();
      final ts = DateTime.now().millisecondsSinceEpoch;
      final fileName = 'TrabekPrey_KhmerDub_$ts.mp4';
      final outPath = '${tempDir.path}/$fileName';

      final origVol =
          state.isOriginalAudioMuted ? 0.0 : state.originalAudioVolume;

      await FFmpegService().addAudioToVideo(
        state.videoPath!,
        state.khmerTtsAudioPath!,
        outPath,
        originalVolume: origVol,
        voiceVolume: state.voiceVolume,
      );

      _ensureActive();
      state = state.copyWith(
        progress: 0.85,
        statusMessage: '💾 កំពុងរក្សាទុកចូល Gallery (Movies/TrabekPreyDub)...',
      );

      String galleryUri = outPath;
      try {
        galleryUri = await FFmpegService().saveVideoToGallery(
          outPath,
          fileName,
        );
      } catch (_) {
        // Still keep temp MP4 so user can Share immediately
      }

      state = state.copyWith(
        isProcessing: false,
        activeJob: DubbingJob.none,
        progress: 1.0,
        exportedVideoPath: outPath,
        exportedGalleryUri: galleryUri,
        statusMessage: '🎉 Export MP4 ជោគជ័យ! រក្សាទុកក្នុង Movies/TrabekPreyDub',
      );
      return outPath;
    } on _ProcessCancelled {
      _onStopped();
      return null;
    } catch (e) {
      _onFailed('Export failed: $e');
      return null;
    }
  }

  /// Writes the translated Khmer cues as a tagged `.srt` file ready to share.
  Future<String> exportSrtFile() async {
    final buf = StringBuffer();
    int num = 1;
    for (final s in state.segments) {
      final txt = (s.translation ?? '').trim().isNotEmpty
          ? s.translation!.trim()
          : s.text.trim();
      if (txt.isEmpty) continue;
      final st = KhmerTextUtils.formatSrtTimeMs((s.startTime * 1000).round());
      final et = KhmerTextUtils.formatSrtTimeMs((s.endTime * 1000).round());
      buf.writeln(num++);
      buf.writeln('$st --> $et');
      buf.writeln('[${s.speakerTag}] $txt');
      buf.writeln();
    }
    final dir = await getTemporaryDirectory();
    final path =
        '${dir.path}/TrabekPrey_Khmer_${DateTime.now().millisecondsSinceEpoch}.srt';
    await File(path).writeAsString(buf.toString());
    return path;
  }

  void stopProcess() {
    if (!state.isProcessing) return;
    _cancelRequested = true;
  }

  void _ensureActive() {
    if (_cancelRequested) throw const _ProcessCancelled();
  }

  void _onStopped() {
    state = state.copyWith(
      isProcessing: false,
      activeJob: DubbingJob.none,
      statusMessage: 'Process stopped',
      isPreviewPlaying: false,
    );
  }

  void _onFailed(String message) {
    state = state.copyWith(
      isProcessing: false,
      activeJob: DubbingJob.none,
      error: message,
      statusMessage: '',
      isPreviewPlaying: false,
    );
  }
}

final dubbingProvider =
    StateNotifierProvider<DubbingNotifier, DubbingState>((ref) {
  return DubbingNotifier();
});
