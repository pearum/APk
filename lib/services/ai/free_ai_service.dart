import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../core/constants/app_constants.dart';
import '../../core/utils/khmer_text_utils.dart';
import '../gemini/gemini_service.dart';

/// Translated line plus detected speaker gender (`"male"` / `"female"`).
class TranslatedLine {
  final String text;
  final String speakerTag; // 'ប្រុសពេញវ័យ' or 'ស្រីពេញវ័យ'

  const TranslatedLine({
    required this.text,
    this.speakerTag = '',
  });
}

/// Free-tier AI services (zero paid API keys required):
///  - Groq Cloud Free Whisper (`whisper-large-v3` / `whisper-large-v3-turbo`)
///  - Groq Cloud Free LLM (`llama-3.3-70b-versatile` / `qwen/qwen3-32b`)
///  - Google Translate Free (`translate.googleapis.com` `gtx`, NO API key)
class FreeAiService {
  static final FreeAiService _instance = FreeAiService._();
  factory FreeAiService() => _instance;
  FreeAiService._();

  // --------------------------------------------------------------------------
  // Groq Free Key Validation
  // --------------------------------------------------------------------------

  Future<bool> testGroqApiKey(String apiKey) async {
    final key = apiKey.trim();
    if (key.isEmpty) return false;
    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 15);
    try {
      final req = await client.getUrl(
        Uri.parse('https://api.groq.com/openai/v1/models'),
      );
      req.headers.set('Authorization', 'Bearer $key');
      final res = await req.close().timeout(const Duration(seconds: 15));
      await res.drain<void>();
      return res.statusCode == 200;
    } finally {
      client.close(force: true);
    }
  }

  // --------------------------------------------------------------------------
  // Groq Free Whisper STT (Audio -> timestamped segments)
  // --------------------------------------------------------------------------

  Future<List<CaptionResult>> transcribeWithGroqWhisper({
    required String audioPath,
    required String apiKey,
    String? language,
  }) async {
    final key = apiKey.trim();
    if (key.isEmpty) {
      throw Exception('សូមបញ្ចូល Groq API Key (Free) ជាមុនសិន!');
    }
    final file = File(audioPath);
    if (!file.existsSync()) {
      throw Exception('Audio file not found: $audioPath');
    }
    final fileBytes = await file.readAsBytes();
    if (fileBytes.length > AppConstants.groqMaxUploadBytes) {
      throw Exception(
        'ឯកសារសម្លេងធំពេក (${(fileBytes.length / 1024 / 1024).toStringAsFixed(1)} MB > 24 MB). '
        'សូមកាត់វីដេអូឱ្យខ្លីជាងនេះ។',
      );
    }

    final models = [
      AppConstants.groqWhisperModel,
      AppConstants.groqWhisperFallbackModel,
    ];
    Object? lastError;

    for (final model in models) {
      try {
        final result = await _postGroqWhisper(
          fileBytes: fileBytes,
          filename: file.uri.pathSegments.last,
          apiKey: key,
          model: model,
          language: language,
        );
        if (result.isNotEmpty) return result;
      } catch (e) {
        lastError = e;
      }
    }
    throw Exception('Groq Whisper STT failed: $lastError');
  }

  Future<List<CaptionResult>> _postGroqWhisper({
    required List<int> fileBytes,
    required String filename,
    required String apiKey,
    required String model,
    String? language,
  }) async {
    final boundary = '----TrabekPreyBoundary${DateTime.now().millisecondsSinceEpoch}';
    final bodyBuilder = BytesBuilder();

    void addField(String name, String value) {
      bodyBuilder.add(utf8.encode('--$boundary\r\n'));
      bodyBuilder.add(
        utf8.encode('Content-Disposition: form-data; name="$name"\r\n\r\n'),
      );
      bodyBuilder.add(utf8.encode('$value\r\n'));
    }

    addField('model', model);
    addField('response_format', 'verbose_json');
    addField('timestamp_granularities[]', 'segment');
    if (language != null && language.isNotEmpty && language != 'auto') {
      addField('language', language);
    }

    final safeFilename = filename.isEmpty ? 'audio.m4a' : filename;
    bodyBuilder.add(utf8.encode('--$boundary\r\n'));
    bodyBuilder.add(
      utf8.encode(
        'Content-Disposition: form-data; name="file"; filename="$safeFilename"\r\n'
        'Content-Type: audio/mp4\r\n\r\n',
      ),
    );
    bodyBuilder.add(fileBytes);
    bodyBuilder.add(utf8.encode('\r\n--$boundary--\r\n'));

    final payload = bodyBuilder.toBytes();
    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 25);
    try {
      final req = await client.postUrl(Uri.parse(AppConstants.groqSttUrl));
      req.headers.set('Authorization', 'Bearer $apiKey');
      req.headers.set(
        'Content-Type',
        'multipart/form-data; boundary=$boundary',
      );
      req.contentLength = payload.length;
      req.add(payload);

      final res = await req.close().timeout(const Duration(seconds: 120));
      final bodyText = await utf8.decodeStream(res);
      if (res.statusCode != 200) {
        throw Exception('HTTP ${res.statusCode}: ${_shortBody(bodyText)}');
      }

      final data = jsonDecode(bodyText) as Map<String, dynamic>;
      final detectedLang = data['language']?.toString() ?? 'auto';
      final rawSegments = data['segments'];
      final results = <CaptionResult>[];

      if (rawSegments is List) {
        for (final seg in rawSegments) {
          if (seg is! Map) continue;
          final txt = (seg['text'] ?? '').toString().trim();
          if (txt.isEmpty) continue;
          final start = _toDouble(seg['start']);
          final end = _toDouble(seg['end']);
          results.add(
            CaptionResult(
              text: txt,
              startTime: start,
              endTime: end > start ? end : start + 1.5,
              languageCode: detectedLang,
            ),
          );
        }
      }

      if (results.isEmpty) {
        final fullText = (data['text'] ?? '').toString().trim();
        if (fullText.isNotEmpty) {
          results.add(
            CaptionResult(
              text: fullText,
              startTime: 0.0,
              endTime: _toDouble(data['duration']).clamp(2.0, 600.0),
              languageCode: detectedLang,
            ),
          );
        }
      }

      if (results.isEmpty) {
        throw Exception('Groq Whisper returned no dialogue segments.');
      }
      return results;
    } finally {
      client.close(force: true);
    }
  }

  // --------------------------------------------------------------------------
  // Groq Free LLM Story-Aware Translation + Speaker Tagging
  // --------------------------------------------------------------------------

  Future<List<TranslatedLine>> translateWithGroqBatched({
    required List<CaptionResult> segments,
    required String targetLanguage,
    required String apiKey,
    void Function(int done, int total)? onProgress,
  }) async {
    final key = apiKey.trim();
    if (key.isEmpty) {
      throw Exception('Groq API Key not configured.');
    }
    if (segments.isEmpty) return const [];

    const chunkSize = 14;
    final totalChunks = (segments.length / chunkSize).ceil();
    final out = List<TranslatedLine>.filled(
      segments.length,
      const TranslatedLine(text: ''),
    );

    final sysPrompt =
        'You are an expert $targetLanguage movie dialogue dubbing translator. '
        'Translate every numbered line by story meaning, emotion, and natural '
        'spoken $targetLanguage dialogue — NEVER literal word-by-word! '
        'Keep lines concise for voice dubbing timing, keep pronouns consistent, '
        'and NEVER leave Chinese or Thai words. '
        'Also infer whether each line is spoken by a male or female character '
        'if not already obvious from context. '
        'Return ONLY numbered lines in this exact format:\n'
        '[1] (male) Translated text here\n'
        '[2] (female) Translated text here';

    for (int c = 0; c < totalChunks; c++) {
      final from = c * chunkSize;
      final to = (from + chunkSize).clamp(0, segments.length);
      final slice = segments.sublist(from, to);

      final userLines = StringBuffer();
      for (int i = 0; i < slice.length; i++) {
        final s = slice[i];
        final hint = s.speakerTag.isNotEmpty ? ' (${s.speakerTag})' : '';
        userLines.writeln('[${i + 1}]$hint: ${s.text}');
      }

      Map<int, TranslatedLine> parsed = {};
      for (final model in AppConstants.groqTranslateModels) {
        for (int attempt = 0; attempt < 2; attempt++) {
          try {
            final content = await _postGroqChat(
              apiKey: key,
              model: model,
              systemPrompt: sysPrompt,
              userPrompt: userLines.toString(),
            );
            parsed = parseNumberedSpeakerLines(content, slice.length);
            if (parsed.isNotEmpty) break;
          } catch (e) {
            if (e.toString().contains('429')) {
              await Future<void>.delayed(
                Duration(milliseconds: 1500 * (attempt + 1)),
              );
              continue;
            }
            break;
          }
        }
        if (parsed.isNotEmpty) break;
      }

      // Free Google Translate fallback for any missing or leaked CJK line
      for (int i = 0; i < slice.length; i++) {
        final candidate = parsed[i + 1];
        if (candidate != null &&
            candidate.text.isNotEmpty &&
            !KhmerTextUtils.containsCjk(candidate.text)) {
          final tag = candidate.speakerTag.isNotEmpty
              ? candidate.speakerTag
              : slice[i].speakerTag;
          out[from + i] = TranslatedLine(
            text: await KhmerTextUtils.cleanThaiFromKhmer(candidate.text),
            speakerTag: tag,
          );
        } else {
          final fb = await googleTranslateSingle(
            slice[i].text,
            targetLangCode: _langCode(targetLanguage),
          );
          out[from + i] = TranslatedLine(
            text: fb,
            speakerTag: slice[i].speakerTag,
          );
        }
      }

      onProgress?.call(c + 1, totalChunks);
    }

    return out;
  }

  Future<String> _postGroqChat({
    required String apiKey,
    required String model,
    required String systemPrompt,
    required String userPrompt,
  }) async {
    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 20);
    try {
      final req = await client.postUrl(Uri.parse(AppConstants.groqChatUrl));
      req.headers.set('Authorization', 'Bearer $apiKey');
      req.headers.set('Content-Type', 'application/json');
      final payload = utf8.encode(jsonEncode({
        'model': model,
        'messages': [
          {'role': 'system', 'content': systemPrompt},
          {'role': 'user', 'content': userPrompt},
        ],
        'temperature': 0.25,
        'max_tokens': 2500,
      }));
      req.contentLength = payload.length;
      req.add(payload);

      final res = await req.close().timeout(const Duration(seconds: 40));
      final body = await utf8.decodeStream(res);
      if (res.statusCode != 200) {
        throw Exception('HTTP ${res.statusCode}: ${_shortBody(body)}');
      }
      final data = jsonDecode(body) as Map<String, dynamic>;
      final choices = data['choices'] as List<dynamic>?;
      if (choices == null || choices.isEmpty) {
        throw Exception('Empty Groq chat response');
      }
      final msg = (choices[0] as Map<String, dynamic>)['message']
          as Map<String, dynamic>?;
      return (msg?['content'] ?? '').toString();
    } finally {
      client.close(force: true);
    }
  }

  // --------------------------------------------------------------------------
  // Google Translate Free (gtx endpoint — ZERO API KEY REQUIRED)
  // --------------------------------------------------------------------------

  Future<String> googleTranslateSingle(
    String text, {
    String targetLangCode = 'km',
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return '';
    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 10);
    try {
      final uri = Uri.parse(
        'https://translate.googleapis.com/translate_a/single'
        '?client=gtx&sl=auto&tl=$targetLangCode&dt=t'
        '&q=${Uri.encodeQueryComponent(trimmed)}',
      );
      final req = await client.getUrl(uri);
      final res = await req.close().timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) return trimmed;
      final body = await utf8.decodeStream(res);
      final data = jsonDecode(body);
      if (data is List && data.isNotEmpty && data[0] is List) {
        final buf = StringBuffer();
        for (final part in data[0] as List) {
          if (part is List && part.isNotEmpty && part[0] != null) {
            buf.write(part[0].toString());
          }
        }
        final out = buf.toString().trim();
        if (out.isNotEmpty) {
          return targetLangCode == 'km'
              ? await KhmerTextUtils.cleanThaiFromKhmer(out)
              : out;
        }
      }
      return trimmed;
    } catch (_) {
      return trimmed;
    } finally {
      client.close(force: true);
    }
  }

  Future<List<TranslatedLine>> translateWithGoogleFreeBatched({
    required List<CaptionResult> segments,
    required String targetLanguage,
    void Function(int done, int total)? onProgress,
  }) async {
    final langCode = _langCode(targetLanguage);
    final out = <TranslatedLine>[];
    for (int i = 0; i < segments.length; i++) {
      final seg = segments[i];
      final tr = await googleTranslateSingle(seg.text, targetLangCode: langCode);
      out.add(TranslatedLine(text: tr, speakerTag: seg.speakerTag));
      onProgress?.call(i + 1, segments.length);
    }
    return out;
  }

  // --------------------------------------------------------------------------
  // Parsers & Helpers
  // --------------------------------------------------------------------------

  /// Parses numbered lines like `[1] (male) ខ្ញុំយល់ហើយ` or `[1] ខ្ញុំយល់ហើយ`.
  static Map<int, TranslatedLine> parseNumberedSpeakerLines(
    String raw,
    int expectedCount,
  ) {
    final result = <int, TranslatedLine>{};
    final lineRegex = RegExp(
      r'^\s*\[?(\d{1,3})\]?[\s.:\-–—]*(?:\(([^)]{1,24})\)|\[([^\]]{1,24})\])?[\s:\-–—]*(.+?)\s*$',
    );
    for (final line in raw.split('\n')) {
      final clean = line.trim();
      if (clean.isEmpty) continue;
      final m = lineRegex.firstMatch(clean);
      if (m == null) continue;
      final idx = int.tryParse(m.group(1) ?? '');
      if (idx == null || idx < 1 || idx > expectedCount) continue;
      final rawGender = (m.group(2) ?? m.group(3) ?? '').trim().toLowerCase();
      var txt = (m.group(4) ?? '').trim();
      // Remove accidental leading speaker tag left in text
      final ext = KhmerTextUtils.extractVoiceTag(txt);
      if (ext.text.isNotEmpty) txt = ext.text;

      String tag = '';
      final g = rawGender.isNotEmpty ? rawGender : ext.tag.toLowerCase();
      if (g.contains('female') ||
          g.contains('woman') ||
          g.contains('girl') ||
          g.contains('ស្រី') ||
          g.contains('sreymom')) {
        tag = 'ស្រីពេញវ័យ';
      } else if (g.contains('male') ||
          g.contains('man') ||
          g.contains('boy') ||
          g.contains('ប្រុស') ||
          g.contains('piseth')) {
        tag = 'ប្រុសពេញវ័យ';
      }

      if (txt.isNotEmpty) {
        result[idx] = TranslatedLine(text: txt, speakerTag: tag);
      }
    }
    return result;
  }

  static String _langCode(String languageName) {
    switch (languageName.trim().toLowerCase()) {
      case 'khmer':
      case 'km':
        return 'km';
      case 'english':
      case 'en':
        return 'en';
      case 'spanish':
      case 'es':
        return 'es';
      case 'french':
      case 'fr':
        return 'fr';
      case 'german':
      case 'de':
        return 'de';
      case 'hindi':
      case 'hi':
        return 'hi';
      case 'portuguese':
      case 'pt':
        return 'pt';
      case 'japanese':
      case 'ja':
        return 'ja';
      case 'arabic':
      case 'ar':
        return 'ar';
      default:
        return 'km';
    }
  }

  static double _toDouble(Object? v) {
    if (v is num) return v.toDouble();
    return double.tryParse(v?.toString() ?? '') ?? 0.0;
  }

  static String _shortBody(String text) {
    final t = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    return t.length > 180 ? '${t.substring(0, 180)}…' : t;
  }
}
