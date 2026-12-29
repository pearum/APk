import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/khmer_text_utils.dart';
import '../ai/free_ai_service.dart';

class GeminiService {
  static final GeminiService _instance = GeminiService._();
  factory GeminiService() => _instance;
  GeminiService._();

  String _apiKey = '';
  String _activeModelName = AppConstants.geminiModelName;
  GenerativeModel? _model;
  bool _isInitialized = false;

  bool get isInitialized => _isInitialized;
  String get activeModelName => _activeModelName;

  void initialize(String apiKey, {String? modelName}) {
    _apiKey = apiKey.trim();
    _activeModelName = modelName ?? AppConstants.geminiModelName;
    _model = _createModel(_activeModelName);
    _isInitialized = _apiKey.isNotEmpty;
  }

  GenerativeModel _createModel(String modelName) {
    return GenerativeModel(
      model: modelName,
      apiKey: _apiKey,
      generationConfig: GenerationConfig(
        temperature: 0.25,
        topK: 32,
        topP: 0.95,
        maxOutputTokens: 8192,
        responseMimeType: 'application/json',
      ),
    );
  }

  Future<GenerateContentResponse> _generateWithFallback(
    List<Content> contents,
  ) async {
    if (!_isInitialized || _apiKey.isEmpty) {
      throw Exception('Gemini API Key មិនទាន់បានកំណត់ទេ');
    }
    final candidates = <String>[
      _activeModelName,
      ...AppConstants.geminiFallbackModels
          .where((m) => m != _activeModelName),
    ];

    Object? lastError;
    for (final modelName in candidates) {
      try {
        final model =
            modelName == _activeModelName && _model != null
                ? _model!
                : _createModel(modelName);
        final res = await model.generateContent(contents);
        _activeModelName = modelName;
        _model = model;
        return res;
      } catch (e) {
        lastError = e;
        final msg = e.toString().toLowerCase();
        // Only switch model when model not found / unsupported / rate limited
        if (msg.contains('not found') ||
            msg.contains('404') ||
            msg.contains('429') ||
            msg.contains('quota') ||
            msg.contains('unavailable')) {
          continue;
        }
        rethrow;
      }
    }
    throw Exception('Gemini failed across free models: $lastError');
  }

  /// Transcribes dialogue from a video OR compact extracted audio file (`.m4a`/`.mp3`)
  /// using Gemini free-tier multimodal input, including speaker gender detection
  /// (`"male"` -> Piseth, `"female"` -> Sreymom).
  Future<List<CaptionResult>> transcribeVideo(String mediaPath) async {
    if (!_isInitialized) throw Exception('Gemini not initialized');

    final file = File(mediaPath);
    if (!file.existsSync()) {
      throw Exception('Media file not found: $mediaPath');
    }
    final bytes = await file.readAsBytes();
    if (bytes.lengthInBytes > AppConstants.geminiMaxInlineBytes) {
      throw Exception(
        'ឯកសារធំពេកសម្រាប់ Gemini Free inline upload '
        '(${(bytes.lengthInBytes / 1024 / 1024).toStringAsFixed(1)} MB > 19 MB). '
        'សូមបំបែកសម្លេង ឬប្រើ Groq Whisper Free!',
      );
    }

    final mimeType = _mediaMime(mediaPath);
    const prompt =
        'You are a professional movie transcriber and speaker gender detector. '
        'Transcribe ALL spoken dialogue in this media. Ignore music, noise and '
        'background sounds. For every dialogue line return:\n'
        '- "start": start time in seconds (number)\n'
        '- "end": end time in seconds (number)\n'
        '- "speaker": "male" if the speaker sounds male, or "female" if female\n'
        '- "text": verbatim spoken dialogue text\n'
        'Return ONLY a JSON array ordered by start time: '
        '[{"start": 0.5, "end": 2.4, "speaker": "female", "text": "..."}] '
        'Do not add commentary or markdown.';

    final response = await _generateWithFallback([
      Content.multi([
        TextPart(prompt),
        DataPart(mimeType, bytes),
      ]),
    ]);

    final raw = response.text;
    if (raw == null || raw.trim().isEmpty) {
      throw Exception('Empty response from Gemini');
    }
    return _parseCaptions(raw);
  }

  /// Legacy caption-generation entry point kept for AIModule.
  Future<List<CaptionResult>> generateCaptions(String mediaPath) async {
    return transcribeVideo(mediaPath);
  }

  /// Story-aware Khmer movie dubbing translation with automatic male/female
  /// speaker detection (mapped strictly to Piseth & Sreymom).
  Future<List<TranslatedLine>> translateSegmentsBatched({
    required List<CaptionResult> segments,
    required String targetLanguage,
    void Function(int done, int total)? onProgress,
  }) async {
    if (!_isInitialized) throw Exception('Gemini not initialized');
    if (segments.isEmpty) return const [];

    const batchSize = 20;
    final total = (segments.length / batchSize).ceil();
    final out = List<TranslatedLine>.filled(
      segments.length,
      const TranslatedLine(text: ''),
    );

    for (int b = 0; b < total; b++) {
      final from = b * batchSize;
      final to = (from + batchSize).clamp(0, segments.length);
      final slice = segments.sublist(from, to);

      final items = [
        for (int i = 0; i < slice.length; i++)
          {
            'id': i + 1,
            'speaker': slice[i].speakerTag.isNotEmpty
                ? (KhmerTextUtils.isMaleVoice(slice[i].speakerTag)
                    ? 'male'
                    : 'female')
                : 'unknown',
            'text': slice[i].text,
          },
      ];

      final prompt =
          'You are an expert $targetLanguage movie dialogue translator for voice dubbing. '
          'Translate every item by story meaning, emotion, and natural spoken $targetLanguage '
          '— NEVER literal word-by-word! Keep translations concise to fit speech timing, '
          'keep character pronouns natural and consistent, and NEVER leave Chinese or Thai script. '
          'If "speaker" is "unknown", infer "male" or "female" from context.\n'
          'Return ONLY a JSON array with the exact same length and order:\n'
          '[{"id": 1, "speaker": "male", "text": "..."}]\n\n'
          '${jsonEncode(items)}';

      List<dynamic> decoded = const [];
      try {
        final response = await _generateWithFallback([Content.text(prompt)]);
        final raw = response.text ?? '';
        decoded = _parseJsonArray(raw);
      } catch (_) {
        decoded = const [];
      }

      for (int i = 0; i < slice.length; i++) {
        String trText = '';
        String spTag = slice[i].speakerTag;

        if (i < decoded.length && decoded[i] is Map) {
          final map = decoded[i] as Map;
          trText = (map['text'] ?? '').toString().trim();
          final sp = (map['speaker'] ?? '').toString().trim().toLowerCase();
          if (sp == 'male' || sp == 'ប្រុស') {
            spTag = 'ប្រុសពេញវ័យ';
          } else if (sp == 'female' || sp == 'ស្រី') {
            spTag = 'ស្រីពេញវ័យ';
          }
        }

        if (trText.isEmpty || KhmerTextUtils.containsCjk(trText)) {
          trText = await FreeAiService().googleTranslateSingle(
            slice[i].text,
            targetLangCode: targetLanguage.toLowerCase() == 'khmer' ? 'km' : 'en',
          );
        } else if (targetLanguage.toLowerCase() == 'khmer') {
          trText = await KhmerTextUtils.cleanThaiFromKhmer(trText);
        }

        out[from + i] = TranslatedLine(text: trText, speakerTag: spTag);
      }

      onProgress?.call(b + 1, total);
    }
    return out;
  }

  Future<List<String>> translateTexts(
    List<String> texts,
    String targetLanguage,
  ) async {
    if (!_isInitialized) throw Exception('Gemini not initialized');
    if (texts.isEmpty) return const [];
    final prompt = 'Translate every string in this JSON array to '
        '$targetLanguage. Keep the meaning natural for spoken dubbing and '
        'keep the same order and length. Return ONLY a JSON array of the '
        'translated strings, nothing else.\n${jsonEncode(texts)}';
    final response = await _generateWithFallback([Content.text(prompt)]);
    final raw = response.text;
    if (raw == null || raw.trim().isEmpty) {
      throw Exception('Empty response from Gemini');
    }
    return _parseJsonArray(raw).map((e) => e.toString()).toList();
  }

  Future<String> translateText(String text, String targetLanguage) async {
    final list = await translateTexts([text], targetLanguage);
    return list.isNotEmpty ? list.first : text;
  }

  Future<String> enhanceText(String prompt) async {
    if (!_isInitialized) throw Exception('Gemini not initialized');
    final model = GenerativeModel(
      model: _activeModelName,
      apiKey: _apiKey,
      generationConfig: GenerationConfig(temperature: 0.5),
    );
    final response = await model.generateContent([
      Content.text('Improve this caption text for a video: "$prompt"'),
    ]);
    return response.text ?? prompt;
  }

  Future<List<Color>> extractColors(String imagePath) async {
    throw UnimplementedError('Color extraction would require image upload');
  }

  List<CaptionResult> _parseCaptions(String raw) {
    final list = _parseJsonArray(raw);
    final results = <CaptionResult>[];
    for (final item in list) {
      if (item is! Map) continue;
      final text = item['text']?.toString() ?? '';
      if (text.trim().isEmpty) continue;
      final start = _toDouble(item['start']);
      final end = _toDouble(item['end']);
      final rawSp = (item['speaker'] ?? '').toString().trim().toLowerCase();
      String spTag = '';
      if (rawSp.contains('female') ||
          rawSp.contains('woman') ||
          rawSp.contains('girl') ||
          rawSp.contains('ស្រី')) {
        spTag = 'ស្រីពេញវ័យ';
      } else if (rawSp.contains('male') ||
          rawSp.contains('man') ||
          rawSp.contains('boy') ||
          rawSp.contains('ប្រុស')) {
        spTag = 'ប្រុសពេញវ័យ';
      }
      results.add(
        CaptionResult(
          text: text.trim(),
          startTime: start,
          endTime: end > start ? end : start + 1.5,
          languageCode: item['language']?.toString() ?? 'auto',
          speakerTag: spTag,
        ),
      );
    }
    if (results.isEmpty) throw Exception('Could not parse Gemini transcript');
    return results;
  }

  List<dynamic> _parseJsonArray(String raw) {
    var text = raw.trim();
    final start = text.indexOf('[');
    final end = text.lastIndexOf(']');
    if (start < 0 || end <= start) {
      throw const FormatException('No JSON array found in response');
    }
    text = text.substring(start, end + 1);
    return jsonDecode(text) as List<dynamic>;
  }

  double _toDouble(Object? value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }

  String _mediaMime(String path) {
    final ext = path.split('.').last.toLowerCase();
    switch (ext) {
      case 'm4a':
      case 'mp4a':
        return 'audio/mp4';
      case 'mp3':
        return 'audio/mpeg';
      case 'wav':
        return 'audio/wav';
      case 'aac':
        return 'audio/aac';
      case 'ogg':
        return 'audio/ogg';
      case 'mov':
        return 'video/quicktime';
      case 'webm':
        return 'video/webm';
      case 'mkv':
        return 'video/x-matroska';
      case '3gp':
        return 'video/3gpp';
      default:
        return 'video/mp4';
    }
  }
}

class CaptionResult {
  final String text;
  final double startTime;
  final double endTime;
  final String languageCode;
  final String speakerTag; // 'ប្រុសពេញវ័យ' / 'ស្រីពេញវ័យ' / ''
  final double confidence;

  CaptionResult({
    required this.text,
    required this.startTime,
    required this.endTime,
    this.languageCode = 'auto',
    this.speakerTag = '',
    this.confidence = 0.0,
  });
}

final geminiServiceProvider = Provider((ref) => GeminiService());
