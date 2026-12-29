import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:uuid/uuid.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/khmer_text_utils.dart';

/// Pure-Dart Microsoft Edge Read-Aloud TTS WebSocket client.
///
/// Generates genuine MP3 audio using Microsoft's free neural Khmer voices:
///  - `km-KH-PisethNeural` (+0Hz natural male)
///  - `km-KH-SreymomNeural` (+0Hz natural female)
///
/// Zero paid API keys required. Implements exact `Sec-MS-GEC` v2 DRM token
/// generation matching Python `edge-tts` (`2-143.0.3650.75`).
class EdgeTtsService {
  static final EdgeTtsService _instance = EdgeTtsService._();
  factory EdgeTtsService() => _instance;
  EdgeTtsService._();

  static const String _trustedClientToken = '6A5AA1D4EAFF4E9FB37E23D68491D6F4';
  static const String _wssBaseUrl =
      'wss://speech.platform.bing.com/consumer/speech/synthesize/readaloud/edge/v1'
      '?TrustedClientToken=$_trustedClientToken';
  static const String _chromiumFullVersion = '143.0.3650.75';
  static const String _chromiumMajorVersion = '143';
  static const String _secMsGecVersion = '2-$_chromiumFullVersion';
  static const double _winEpoch = 11644473600.0;
  static const double _sToNs = 1e9;
  static const int _u32Mask = 0xFFFFFFFF;

  static const _uuid = Uuid();
  static double _clockSkewSeconds = 0.0;

  /// Synthesizes [text] with ONLY `km-KH-PisethNeural` or `km-KH-SreymomNeural`
  /// (`+0Hz` natural pitch) and writes a genuine MP3 file to [outputPath].
  Future<String> synthesizeToFile({
    required String text,
    required String voiceId,
    required String outputPath,
    String rate = '+0%',
    String volume = '+0%',
    int maxRetries = 3,
  }) async {
    // Strictly lock voice to pure Piseth or Sreymom at +0Hz
    final lockedVoice = KhmerTextUtils.isMaleVoice(voiceId)
        ? AppConstants.voicePisethId
        : AppConstants.voiceSreymomId;

    final cleanText = await KhmerTextUtils.sanitizeKhmerTtsText(text);
    if (cleanText.isEmpty) {
      throw Exception('Empty Khmer text after sanitization.');
    }

    final outFile = File(outputPath);
    await outFile.parent.create(recursive: true);

    Object? lastError;
    for (int attempt = 1; attempt <= maxRetries; attempt++) {
      try {
        final audioBytes = await _streamOnce(
          text: cleanText,
          voiceId: lockedVoice,
          rate: rate,
          volume: volume,
        );
        if (audioBytes.length < 400) {
          throw Exception('Received empty/tiny MP3 (${audioBytes.length} bytes)');
        }
        await outFile.writeAsBytes(audioBytes, flush: true);
        return outputPath;
      } catch (e) {
        lastError = e;
        if (attempt < maxRetries) {
          await Future<void>.delayed(Duration(milliseconds: 500 * attempt));
        }
      }
    }
    throw Exception(
      'Edge-TTS failed for ${KhmerTextUtils.voiceShortLabel(lockedVoice)}: $lastError',
    );
  }

  /// Synthesizes multiple cues concurrently (default concurrency = 3) for fast
  /// dubbing on Android phones.
  Future<List<String>> synthesizeBatch({
    required List<({String text, String voiceId, String rate, String outputPath})>
        jobs,
    int concurrency = 3,
    bool Function()? isCancelled,
    void Function(int done, int total)? onProgress,
  }) async {
    final results = List<String>.filled(jobs.length, '');
    int nextIndex = 0;
    int doneCount = 0;
    Object? firstError;

    Future<void> worker() async {
      while (true) {
        if (isCancelled?.call() == true || firstError != null) return;
        final idx = nextIndex++;
        if (idx >= jobs.length) return;
        final job = jobs[idx];
        try {
          final path = await synthesizeToFile(
            text: job.text,
            voiceId: job.voiceId,
            outputPath: job.outputPath,
            rate: job.rate,
          );
          results[idx] = path;
          doneCount++;
          onProgress?.call(doneCount, jobs.length);
        } catch (e) {
          firstError ??= e;
          return;
        }
      }
    }

    final workerCount = min(max(1, concurrency), max(1, jobs.length));
    await Future.wait(List.generate(workerCount, (_) => worker()));
    if (firstError != null) throw firstError!;
    return results;
  }

  Future<Uint8List> _streamOnce({
    required String text,
    required String voiceId,
    required String rate,
    required String volume,
  }) async {
    final connId = _connectId();
    final gec = generateSecMsGecV2();
    final url = '$_wssBaseUrl'
        '&ConnectionId=$connId'
        '&Sec-MS-GEC=$gec'
        '&Sec-MS-GEC-Version=$_secMsGecVersion';

    final headers = <String, dynamic>{
      'Pragma': 'no-cache',
      'Cache-Control': 'no-cache',
      'Origin': 'chrome-extension://jdiccldimpdaibmpdkjnbmckianbfold',
      'Sec-WebSocket-Version': '13',
      'User-Agent':
          'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
          '(KHTML, like Gecko) Chrome/$_chromiumMajorVersion.0.0.0 '
          'Safari/537.36 Edg/$_chromiumMajorVersion.0.0.0',
      'Accept-Language': 'en-US,en;q=0.9',
      'Cookie': 'muid=${_generateMuid()};',
    };

    WebSocket? ws;
    final audioBuilder = BytesBuilder(copy: false);
    final done = Completer<void>();

    try {
      ws = await WebSocket.connect(url, headers: headers)
          .timeout(const Duration(seconds: 15));

      final sub = ws.listen(
        (event) {
          if (done.isCompleted) return;
          try {
            if (event is String) {
              final sep = event.indexOf('\r\n\r\n');
              final headerPart = sep >= 0 ? event.substring(0, sep) : event;
              if (headerPart.contains('Path:turn.end')) {
                done.complete();
              }
            } else if (event is List<int>) {
              final bytes =
                  event is Uint8List ? event : Uint8List.fromList(event);
              if (bytes.length < 2) return;
              final headerLen = (bytes[0] << 8) | bytes[1];
              if (headerLen > bytes.length || headerLen < 0) return;
              final headerStr = ascii.decode(
                bytes.sublist(2, min(2 + headerLen, bytes.length)),
                allowInvalid: true,
              );
              if (!headerStr.contains('Path:audio')) return;
              final dataOffset = 2 + headerLen;
              if (dataOffset < bytes.length) {
                if (headerStr.contains('audio/mpeg')) {
                  audioBuilder.add(bytes.sublist(dataOffset));
                }
              }
            }
          } catch (e) {
            if (!done.isCompleted) done.completeError(e);
          }
        },
        onError: (Object err) {
          if (!done.isCompleted) done.completeError(err);
        },
        onDone: () {
          if (!done.isCompleted) done.complete();
        },
        cancelOnError: true,
      );

      final ts = _jsDateString();
      ws.add(
        'X-Timestamp:$ts\r\n'
        'Content-Type:application/json; charset=utf-8\r\n'
        'Path:speech.config\r\n\r\n'
        '{"context":{"synthesis":{"audio":{"metadataoptions":{'
        '"sentenceBoundaryEnabled":"false","wordBoundaryEnabled":"false"'
        '},'
        '"outputFormat":"audio-24khz-48kbitrate-mono-mp3"'
        '}}}}\r\n',
      );

      final ssml =
          "<speak version='1.0' xmlns='http://www.w3.org/2001/10/synthesis' xml:lang='km-KH'>"
          "<voice name='$voiceId'>"
          "<prosody pitch='+0Hz' rate='$rate' volume='$volume'>"
          '${_xmlEscape(_stripControlChars(text))}'
          '</prosody>'
          '</voice>'
          '</speak>';

      ws.add(
        'X-RequestId:${_connectId()}\r\n'
        'Content-Type:application/ssml+xml\r\n'
        'X-Timestamp:${ts}Z\r\n'
        'Path:ssml\r\n\r\n'
        '$ssml',
      );

      await done.future.timeout(const Duration(seconds: 25));
      await sub.cancel();
    } on WebSocketException catch (e) {
      // Adjust clock skew slightly if server rejects handshake
      final msg = e.message;
      if (msg.contains('403')) {
        await _syncClockSkew();
      }
      rethrow;
    } finally {
      try {
        await ws?.close();
      } catch (_) {}
    }

    return audioBuilder.takeBytes();
  }

  Future<void> _syncClockSkew() async {
    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 6);
    try {
      final req = await client.headUrl(
        Uri.parse('https://speech.platform.bing.com/'),
      );
      final res = await req.close().timeout(const Duration(seconds: 6));
      final dateHeader = res.headers.value(HttpHeaders.dateHeader);
      await res.drain<void>();
      if (dateHeader != null && dateHeader.isNotEmpty) {
        final serverDt = HttpDate.parse(dateHeader).toUtc();
        final serverSec = serverDt.millisecondsSinceEpoch / 1000.0;
        final localSec =
            DateTime.now().toUtc().millisecondsSinceEpoch / 1000.0;
        _clockSkewSeconds = serverSec - localSec;
      }
    } catch (_) {
      // Ignore clock sync failure
    } finally {
      client.close(force: true);
    }
  }

  // --------------------------------------------------------------------------
  // Sec-MS-GEC v2 Token Generator (Exact Dart Port of edge_tts/drm.py)
  // --------------------------------------------------------------------------

  static const List<int> _sha256Initial = [
    0x6A09E667,
    0xBB67AE85,
    0x3C6EF372,
    0xA54FF53A,
    0x510E527F,
    0x9B05688C,
    0x1F83D9AB,
    0x5BE0CD19,
  ];

  static const List<int> _sha256State = [
    0xFD9FBEA2,
    0x91243CE7,
    0xBE499094,
    0xCD2E1E0A,
    0x6C006F49,
    0x04BD35AB,
    0xFEB0A7E4,
    0x03EFFBD2,
  ];

  static const List<int> _sha256Schedule = [
    0xEB24BF9E,
    0x1558691F,
    0xA0C09EE2,
    0x0CFA32BA,
    0xA622EE8C,
    0xD1DD9491,
    0xC0DD25A0,
    0xF9E70AB6,
    0xF0C31573,
    0x7058CE4E,
    0x7188E606,
    0x00E5AB33,
    0xD258B060,
    0x72766564,
  ];

  static const List<int> _sha256RoundConstants = [
    0x428A2F98, 0x71374491, 0xB5C0FBCF, 0xE9B5DBA5,
    0x3956C25B, 0x59F111F1, 0x923F82A4, 0xAB1C5ED5,
    0xD807AA98, 0x12835B01, 0x243185BE, 0x550C7DC3,
    0x72BE5D74, 0x80DEB1FE, 0x9BDC06A7, 0xC19BF174,
    0xE49B69C1, 0xEFBE4786, 0x0FC19DC6, 0x240CA1CC,
    0x2DE92C6F, 0x4A7484AA, 0x5CB0A9DC, 0x76F988DA,
    0x983E5152, 0xA831C66D, 0xB00327C8, 0xBF597FC7,
    0xC6E00BF3, 0xD5A79147, 0x06CA6351, 0x14292967,
    0x27B70A85, 0x2E1B2138, 0x4D2C6DFC, 0x53380D13,
    0x650A7354, 0x766A0ABB, 0x81C2C92E, 0x92722C85,
    0xA2BFE8A1, 0xA81A664B, 0xC24B8B70, 0xC76C51A3,
    0xD192E819, 0xD6990624, 0xF40E3585, 0x106AA070,
    0x19A4C116, 0x1E376C08, 0x2748774C, 0x34B0BCB5,
    0x391C0CB3, 0x4ED8AA4A, 0x5B9CCA4F, 0x682E6FF3,
    0x748F82EE, 0x78A5636F, 0x84C87814, 0x8CC70208,
    0x90BEFFFA, 0xA4506CEB, 0xBEF9A3F7, 0xC67178F2,
  ];

  static const int _sha256Adjustment = 0xC9DC06A7;
  static const int _sha256Sigma0Adjustment = 0x059C0B80;
  static const int _sha256Sigma1Adjustment = 0x000B92C0;

  static const List<List<int>> _cs64Coefficients = [
    [0xE82E91B1, 0xB32700D0],
    [0x44DE24C6, 0x88DFF51D],
    [0x3BEB65BC, 0x29514038],
    [0xC89C5933, 0xB328CBDF],
    [0x8D1EC211, 0xD405B4D5],
    [0x314EF5D5, 0x26E55F3C],
    [0xE92491B1, 0x607801C6],
    [0xF0A5B9D5, 0x82B2C1FB],
    [0x06064CF3, 0xFA51A3DA],
    [0xDA79FA60, 0x207CC464],
    [0xBED20560, 0x3C3C74F3],
    [0x89F9C9F8, 0xD2D14B61],
    [0x35FA38C6, 0xBB04A2C1],
    [0xCB49E3C6, 0xC5626167],
  ];
  static const int _cs64Factor = 0x82893933;
  static const int _cs64Adjustment0 = 0xF2F90B1A;
  static const int _cs64Adjustment1 = 0x0B1A0000;

  static int _rotr32(int v, int n) {
    final x = v & _u32Mask;
    return ((x >> n) | (x << (32 - n))) & _u32Mask;
  }

  static int _rol16(int v) {
    final x = v & _u32Mask;
    return ((x << 16) | (x >> 16)) & _u32Mask;
  }

  static int _sigma0(int v) {
    final x = v & _u32Mask;
    return (_rotr32(x, 7) ^ _rotr32(x, 18) ^ (x >> 3)) & _u32Mask;
  }

  static int _sigma1(int v) {
    final x = v & _u32Mask;
    return (_rotr32(x, 17) ^ _rotr32(x, 19) ^ (x >> 10)) & _u32Mask;
  }

  static int _bigSigma0(int v) {
    final x = v & _u32Mask;
    return (_rotr32(x, 2) ^ _rotr32(x, 13) ^ _rotr32(x, 22)) & _u32Mask;
  }

  static int _bigSigma1(int v) {
    final x = v & _u32Mask;
    return (_rotr32(x, 6) ^ _rotr32(x, 11) ^ _rotr32(x, 25)) & _u32Mask;
  }

  static void _expandSchedule(List<int> words, [int firstWord = 16]) {
    for (int i = firstWord; i < 64; i++) {
      final sum = (_sigma1(words[i - 2]) +
              words[i - 7] +
              _sigma0(words[i - 15]) +
              words[i - 16]) &
          _u32Mask;
      words.add(sum);
    }
  }

  static List<int> _sha256Rounds(
    List<int> state,
    List<int> words, [
    int firstRound = 0,
  ]) {
    int a = state[0], b = state[1], c = state[2], d = state[3];
    int e = state[4], f = state[5], g = state[6], h = state[7];
    final useAdjusted = firstRound == 14;
    for (int i = firstRound; i < 64; i++) {
      final k = (useAdjusted && i == 14)
          ? _sha256Adjustment
          : _sha256RoundConstants[i];
      final ch = (g ^ (e & (f ^ g))) & _u32Mask;
      final maj = ((a & b) | (c & (a | b))) & _u32Mask;
      final t1 = (h + _bigSigma1(e) + ch + k + words[i]) & _u32Mask;
      final t2 = (_bigSigma0(a) + maj) & _u32Mask;
      h = g;
      g = f;
      f = e;
      e = (d + t1) & _u32Mask;
      d = c;
      c = b;
      b = a;
      a = (t1 + t2) & _u32Mask;
    }
    return [a, b, c, d, e, f, g, h];
  }

  static List<int> _sha256Init(Uint8List data7) {
    final words = List<int>.filled(14, 0, growable: true);
    words.add((data7[0] << 16) | (data7[1] << 8) | data7[2]);
    words.add(
      ((data7[3] << 24) | (data7[4] << 16) | (data7[5] << 8) | data7[6]) &
          _u32Mask,
    );
    for (int i = 16; i < 30; i++) {
      int value = _sha256Schedule[i - 16];
      if (i - 2 >= 14) {
        final s1 = _sigma1(words[i - 2]);
        value += (i == 16) ? (s1 ^ _sha256Sigma1Adjustment) : s1;
      }
      if (i - 7 >= 14) {
        value += words[i - 7];
      }
      if (i - 15 >= 14) {
        final s0 = _sigma0(words[i - 15]);
        value += (i == 29) ? (s0 ^ _sha256Sigma0Adjustment) : s0;
      }
      words.add(value & _u32Mask);
    }
    words.add(
      (_sigma1(words[28]) +
              words[23] +
              _sigma0(words[15]) +
              words[14] +
              _sha256Adjustment -
              _sha256RoundConstants[14]) &
          _u32Mask,
    );
    _expandSchedule(words, 31);
    final working = _sha256Rounds(_sha256State, words, 14);
    return List<int>.generate(
      8,
      (i) => (_sha256Initial[i] + working[i]) & _u32Mask,
    );
  }

  static Uint8List _sha256Digest(Uint8List data) {
    final totalLen = 57 + data.length;
    final padZeros = (55 - totalLen) % 64;
    final paddedLen = (data.length - 7) + 1 + padZeros + 8;
    final padded = Uint8List(paddedLen);
    padded.setRange(0, data.length - 7, data, 7);
    padded[data.length - 7] = 0x80;
    final bitLen = BigInt.from(totalLen) * BigInt.from(8);
    final bd = ByteData.sublistView(padded);
    bd.setUint32(paddedLen - 8, (bitLen >> 32).toInt() & _u32Mask, Endian.big);
    bd.setUint32(paddedLen - 4, bitLen.toInt() & _u32Mask, Endian.big);

    var state = _sha256Init(data.sublist(0, 7));
    for (int offset = 0; offset < paddedLen; offset += 64) {
      final words = <int>[];
      for (int j = 0; j < 16; j++) {
        words.add(bd.getUint32(offset + j * 4, Endian.big));
      }
      _expandSchedule(words, 16);
      final working = _sha256Rounds(state, words, 0);
      state = List<int>.generate(
        8,
        (i) => (state[i] + working[i]) & _u32Mask,
      );
    }

    final out = Uint8List(32);
    final outBd = ByteData.sublistView(out);
    for (int i = 0; i < 8; i++) {
      outBd.setUint32(i * 4, state[i], Endian.big);
    }
    return out;
  }

  static List<int> _wordsLe4Even(Uint8List data) {
    final pad = (-data.length) % 4;
    final padded = Uint8List(data.length + pad);
    padded.setRange(0, data.length, data);
    final bd = ByteData.sublistView(padded);
    final words = <int>[];
    for (int i = 0; i < padded.length; i += 4) {
      words.add(bd.getUint32(i, Endian.little));
    }
    if (words.length.isOdd) words.add(0);
    return words;
  }

  static Uint8List _cs64Digest(Uint8List data, Uint8List sha256Digest) {
    final digestBd = ByteData.sublistView(sha256Digest);
    final keyA = (digestBd.getUint32(0, Endian.little) | 1) & _u32Mask;
    final keyB = (digestBd.getUint32(4, Endian.little) | 1) & _u32Mask;
    final factorA = (keyA * _cs64Factor) & _u32Mask;
    final factorB = (keyB * _cs64Factor) & _u32Mask;

    final terms = <int>[];
    final offsets = <int>[];
    for (int i = 0; i < _cs64Coefficients.length; i++) {
      final coeff = _cs64Coefficients[i][0];
      final off = _cs64Coefficients[i][1];
      terms.add((coeff * (i.isEven ? factorA : factorB)) & _u32Mask);
      offsets.add(off & _u32Mask);
    }

    final zeroPrefixed = Uint8List(1 + data.length);
    zeroPrefixed.setRange(1, 1 + data.length, data);
    final words = _wordsLe4Even(zeroPrefixed);
    for (int i = 0; i < words.length; i++) {
      final w = words[i];
      int term = (w * (i.isEven ? keyA : keyB)) & _u32Mask;
      int off = (_rol16(w) * (i.isEven ? 0xEF0569FB : 0xC31713DB)) & _u32Mask;
      if (i == 0) {
        term = (term + ((_cs64Adjustment0 * factorA) & _u32Mask)) & _u32Mask;
        off = (off + _cs64Adjustment1) & _u32Mask;
      }
      terms.add(term);
      offsets.add(off);
    }

    int swapAcc = 0, swapLast = 0, state = 0, acc = 0;
    for (int i = 0; i < terms.length; i += 2) {
      final x = terms[i];
      final y = terms[i + 1];

      int t = _rol16((offsets[i] + x) & _u32Mask);
      int q = (t * 0x76F50F34) & _u32Mask;
      swapAcc = (swapAcc + (((_rol16(q) * 0xC3EFEA97) & _u32Mask) + q)) & _u32Mask;

      t = _rol16((offsets[i + 1] + y) & _u32Mask);
      q = (t * 0x1881CE3C) & _u32Mask;
      swapLast = (((_rol16(q) * 0x35BD1EC9) & _u32Mask) + q) & _u32Mask;
      swapAcc = (swapAcc + swapLast) & _u32Mask;

      state = ((state * keyA) + x) & _u32Mask;
      state = (_rol16(state) * 0xCF98B111) & _u32Mask;
      state = (_rol16(state) * 0x87085B9F) & _u32Mask;
      state = (_rol16(state) * 0x12CEB96D) & _u32Mask;
      state = (_rol16(state) * 0x257E1D83) & _u32Mask;
      acc = (acc + state) & _u32Mask;

      t = ((state * keyB) + y) & _u32Mask;
      t = (_rol16(t) * 0xA27416F5) & _u32Mask;
      t = (_rol16(t) * 0xD38396FF) & _u32Mask;
      state = (_rol16((_rol16(t) * 0x7C932B89) & _u32Mask) * 0xBFA49F69) &
          _u32Mask;
      acc = (acc + state) & _u32Mask;
    }

    final out = Uint8List(8);
    final bd = ByteData.sublistView(out);
    bd.setUint32(0, (swapLast ^ state) & _u32Mask, Endian.little);
    bd.setUint32(4, (swapAcc ^ acc) & _u32Mask, Endian.little);
    return out;
  }

  static String _toUpperHex(Uint8List bytes) {
    final buf = StringBuffer();
    for (final b in bytes) {
      buf.write(b.toRadixString(16).padLeft(2, '0'));
    }
    return buf.toString().toUpperCase();
  }

  /// Generates a v2 `Sec-MS-GEC` token (`"<16 hex>-<64 hex>"`).
  static String generateSecMsGecV2({double? unixTimestamp}) {
    final nowSec = unixTimestamp ??
        (DateTime.now().toUtc().millisecondsSinceEpoch / 1000.0 +
            _clockSkewSeconds);
    var ticks = nowSec + _winEpoch;
    ticks -= ticks % 300;
    final fileTime = (ticks * (_sToNs / 100)).round();
    final strToHash = Uint8List.fromList(
      ascii.encode('$fileTime$_trustedClientToken'),
    );
    final sha256 = _sha256Digest(strToHash);
    final cs64 = _cs64Digest(strToHash, sha256);
    return '${_toUpperHex(cs64)}-${_toUpperHex(sha256)}';
  }

  // --------------------------------------------------------------------------
  // Small Helpers
  // --------------------------------------------------------------------------

  static String _connectId() => _uuid.v4().replaceAll('-', '');

  static String _generateMuid() {
    final rng = Random.secure();
    final bytes = Uint8List.fromList(List.generate(16, (_) => rng.nextInt(256)));
    return _toUpperHex(bytes);
  }

  static String _jsDateString() {
    final now = DateTime.now().toUtc();
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final wd = days[now.weekday - 1];
    final mo = months[now.month - 1];
    final d = now.day.toString().padLeft(2, '0');
    final h = now.hour.toString().padLeft(2, '0');
    final m = now.minute.toString().padLeft(2, '0');
    final s = now.second.toString().padLeft(2, '0');
    return '$wd $mo $d ${now.year} $h:$m:$s GMT+0000 (Coordinated Universal Time)';
  }

  static String _stripControlChars(String s) {
    final buf = StringBuffer();
    for (final code in s.runes) {
      if ((code >= 0 && code <= 8) ||
          (code >= 11 && code <= 12) ||
          (code >= 14 && code <= 31)) {
        buf.write(' ');
      } else {
        buf.writeCharCode(code);
      }
    }
    return buf.toString();
  }

  static String _xmlEscape(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&apos;');
}
