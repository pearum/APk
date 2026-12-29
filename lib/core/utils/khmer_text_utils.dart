import 'dart:convert';
import 'dart:io';

import '../constants/app_constants.dart';

/// Utilities ported from TrabekPrey_Kaggle_Full_AI.ipynb for natural Khmer
/// dubbing, strict Piseth/Sreymom voice mapping, and SRT import/export.
class KhmerTextUtils {
  KhmerTextUtils._();

  static const Map<String, String> _khmerToAsciiDigits = {
    '០': '0',
    '១': '1',
    '២': '2',
    '៣': '3',
    '៤': '4',
    '៥': '5',
    '៦': '6',
    '៧': '7',
    '៨': '8',
    '៩': '9',
  };

  static const List<String> _ones = [
    '',
    'មួយ',
    'ពីរ',
    'បី',
    'បួន',
    'ប្រាំ',
    'ប្រាំមួយ',
    'ប្រាំពីរ',
    'ប្រាំបី',
    'ប្រាំបួន',
  ];

  static const List<String> _tens = [
    '',
    'ដប់',
    'ម្ភៃ',
    'សាមសិប',
    'សែសិប',
    'ហាសិប',
    'ហុកសិប',
    'ចិតសិប',
    'ប៉ែតសិប',
    'កៅសិប',
  ];

  static const Map<String, String> _thaiReplacements = {
    'ปลา': 'ត្រី',
    'น้ำ': 'ទឹក',
    'ข้าว': 'បាយ',
    'ไก่': 'មាន់',
    'หมู': 'ជ្រូក',
    'กุ้ง': 'បង្គា',
    'แม่น้ำ': 'ទន្លេ',
    'ทะเล': 'សមុទ្រ',
    'ครับ': 'បាទ',
    'ค่ะ': 'ចាស',
    'พี่': 'បង',
    'น้อง': 'អូន',
  };

  static final RegExp _thaiRegex = RegExp(r'[\u0e00-\u0e7f]');
  static final RegExp _khmerRegex = RegExp(r'[\u1780-\u17ff]');
  static final RegExp _cjkRegex = RegExp(r'[\u4e00-\u9fff]');

  static bool containsKhmer(String text) => _khmerRegex.hasMatch(text);
  static bool containsCjk(String text) => _cjkRegex.hasMatch(text);
  static bool containsThai(String text) => _thaiRegex.hasMatch(text);

  static String toAsciiDigits(String text) {
    final buf = StringBuffer();
    for (final rune in text.runes) {
      final ch = String.fromCharCode(rune);
      buf.write(_khmerToAsciiDigits[ch] ?? ch);
    }
    return buf.toString();
  }

  /// Extracts an optional leading `[speaker tag]` from a subtitle line.
  /// Returns `(tag, cleanText)`.
  static ({String tag, String text}) extractVoiceTag(
    String raw, {
    String defaultTag = '',
  }) {
    final trimmed = raw.trim();
    final m = RegExp(r'^\s*\[([^\[\]\r\n]{1,48})\][\s:\-–—]*(.*)$', dotAll: true)
        .firstMatch(trimmed);
    if (m != null) {
      return (
        tag: (m.group(1) ?? '').trim(),
        text: (m.group(2) ?? '').trim(),
      );
    }
    return (tag: defaultTag, text: trimmed);
  }

  /// Converts an integer (0 to 99,999,999) into natural spoken Khmer words.
  static String khmerIntToWords(int value) {
    var n = value;
    if (n <= 0) return 'សូន្យ';

    String underThousand(int num) {
      var x = num;
      final out = StringBuffer();
      if (x >= 100) {
        out.write('${_ones[x ~/ 100]}រយ');
        x %= 100;
      }
      if (x >= 10) {
        out.write(_tens[x ~/ 10]);
        x %= 10;
      }
      if (x > 0) {
        out.write(_ones[x]);
      }
      return out.toString();
    }

    final parts = StringBuffer();
    if (n >= 1000000) {
      parts.write('${khmerIntToWords(n ~/ 1000000)}លាន');
      n %= 1000000;
    }
    if (n >= 100000) {
      parts.write('${_ones[n ~/ 100000]}សែន');
      n %= 100000;
    }
    if (n >= 10000) {
      parts.write('${_ones[n ~/ 10000]}ម៉ឺន');
      n %= 10000;
    }
    if (n >= 1000) {
      parts.write('${_ones[n ~/ 1000]}ពាន់');
      n %= 1000;
    }
    if (n > 0) {
      parts.write(underThousand(n));
    }
    return parts.toString();
  }

  /// Replaces Arabic (0-9) and Khmer (០-៩) integers with spoken Khmer words.
  static String convertNumbersInKhmerText(String text) {
    if (text.isEmpty) return '';
    final noCommas = text.replaceAllMapped(
      RegExp(r'([0-9០-៩]+),([0-9០-៩]{3})'),
      (m) => '${m.group(1)}${m.group(2)}',
    );
    final replaced = noCommas.replaceAllMapped(
      RegExp(r'[0-9០-៩]+'),
      (m) {
        final raw = toAsciiDigits(m.group(0) ?? '');
        final val = int.tryParse(raw);
        if (val != null && val >= 0 && val <= 99999999) {
          return ' ${khmerIntToWords(val)} ';
        }
        return m.group(0) ?? '';
      },
    );
    return replaced.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// Removes leaked Thai script using dictionary replacement and free Google
  /// Translate fallback when needed.
  static Future<String> cleanThaiFromKhmer(String text) async {
    if (text.isEmpty) return '';
    var s = text;
    if (!_thaiRegex.hasMatch(s)) return s;

    for (final entry in _thaiReplacements.entries) {
      s = s.replaceAll(entry.key, entry.value);
    }
    if (_thaiRegex.hasMatch(s)) {
      try {
        final client = HttpClient();
        client.connectionTimeout = const Duration(seconds: 4);
        final uri = Uri.parse(
          'https://translate.googleapis.com/translate_a/single'
          '?client=gtx&sl=th&tl=km&dt=t&q=${Uri.encodeQueryComponent(s)}',
        );
        final req = await client.getUrl(uri);
        final res = await req.close();
        if (res.statusCode == 200) {
          final body = await utf8.decodeStream(res);
          final data = jsonDecode(body);
          if (data is List && data.isNotEmpty && data[0] is List) {
            final buf = StringBuffer();
            for (final part in data[0] as List) {
              if (part is List && part.isNotEmpty && part[0] != null) {
                buf.write(part[0].toString());
              }
            }
            final tr = buf.toString();
            if (tr.isNotEmpty && !_thaiRegex.hasMatch(tr)) {
              s = tr;
            }
          }
        }
        client.close(force: true);
      } catch (_) {
        // Ignore network errors and strip remaining Thai chars below
      }
    }
    s = s.replaceAll(RegExp(r'[\u0e00-\u0e7f]+'), '');
    return s.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// Full Khmer TTS sanitizer before sending to Edge-TTS (Piseth / Sreymom).
  static Future<String> sanitizeKhmerTtsText(String text) async {
    var s = text.replaceAll(RegExp(r'<[^>]+>'), '');
    s = s.replaceAll(RegExp(r'\{[^\}]+\}'), '');
    final extracted = extractVoiceTag(s);
    s = extracted.text.isNotEmpty ? extracted.text : s;
    s = s.replaceAll(RegExp(r'[♪♫#_~*`•\-—–\[\]]+'), ' ');
    s = s.replaceAll(RegExp(r'[\u200b\u200c\u200d\ufeff]'), '');
    s = await cleanThaiFromKhmer(s);
    s = convertNumbersInKhmerText(s);
    return s.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// Strictly maps a speaker tag / preference to ONLY Piseth or Sreymom (+0Hz).
  /// Checks `female` / `ស្រី` BEFORE `male` / `ប្រុស` to avoid substring bugs
  /// (e.g. `"male" in "female"`).
  static String resolveAiVoice(
    String speakerTag, {
    String defaultGender = 'auto',
  }) {
    final pref = defaultGender.trim().toLowerCase();
    if (pref == 'female' ||
        pref == 'sreymom' ||
        pref == 'ស្រី' ||
        pref == 'ស្រីមុំ' ||
        pref == 'ស្ត្រី') {
      return AppConstants.voiceSreymomId;
    }
    if (pref == 'male' ||
        pref == 'piseth' ||
        pref == 'ប្រុស' ||
        pref == 'ពិសិដ្ឋ') {
      return AppConstants.voicePisethId;
    }

    final tag = speakerTag.trim().toLowerCase();
    if (tag.contains('female') ||
        tag.contains('woman') ||
        tag.contains('girl') ||
        tag.contains('sreymom') ||
        tag.contains('ស្រី') ||
        tag.contains('ក្មេងស្រី') ||
        tag.contains('ស្រីមុំ')) {
      return AppConstants.voiceSreymomId;
    }
    if (tag.contains('male') ||
        tag.contains('man') ||
        tag.contains('boy') ||
        tag.contains('piseth') ||
        tag.contains('ប្រុស') ||
        tag.contains('ពិសិដ្ឋ') ||
        tag.contains('ចាស់') ||
        tag.contains('senior')) {
      return AppConstants.voicePisethId;
    }
    return AppConstants.voiceSreymomId;
  }

  static bool isMaleVoice(String voiceIdOrTag) {
    final v = voiceIdOrTag.trim().toLowerCase();
    if (v.contains('sreymom') || v.contains('female') || v.contains('ស្រី')) {
      return false;
    }
    return v.contains('piseth') || v.contains('male') || v.contains('ប្រុស');
  }

  static String voiceShortLabel(String voiceId) {
    return isMaleVoice(voiceId) ? 'ពិសិដ្ឋ' : 'ស្រីមុំ';
  }

  static String voiceFullLabel(String voiceId) {
    return isMaleVoice(voiceId)
        ? AppConstants.voicePisethLabel
        : AppConstants.voiceSreymomLabel;
  }

  static String speakerTagForVoice(String voiceId) {
    return isMaleVoice(voiceId) ? 'ប្រុសពេញវ័យ' : 'ស្រីពេញវ័យ';
  }

  /// Formats milliseconds as SRT timestamp `HH:MM:SS,mmm`.
  static String formatSrtTimeMs(int totalMs) {
    final ms = totalMs < 0 ? 0 : totalMs;
    final h = ms ~/ 3600000;
    final rem1 = ms % 3600000;
    final m = rem1 ~/ 60000;
    final rem2 = rem1 % 60000;
    final s = rem2 ~/ 1000;
    final millis = rem2 % 1000;
    return '${h.toString().padLeft(2, '0')}:'
        '${m.toString().padLeft(2, '0')}:'
        '${s.toString().padLeft(2, '0')},'
        '${millis.toString().padLeft(3, '0')}';
  }

  /// Computes a natural Edge-TTS prosody rate percentage (`+0%`..`+25%`) so
  /// long Khmer translations fit cleanly without robotic chipmunk speed-up.
  static String computeNaturalRate(String text, double slotSeconds) {
    if (slotSeconds <= 0.4 || text.isEmpty) return '+0%';
    // Khmer Edge-TTS reads roughly ~13–15 graphemes/sec naturally
    final approxCharsPerSec = text.length / slotSeconds;
    if (approxCharsPerSec <= 15.0) return '+0%';
    if (approxCharsPerSec <= 18.0) return '+10%';
    if (approxCharsPerSec <= 22.0) return '+18%';
    return '+25%';
  }
}
