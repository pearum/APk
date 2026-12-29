import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AppPreferences {
  static AppPreferences? _instance;
  static const _storage = FlutterSecureStorage();

  static const _keyGeminiApiKey = 'gemini_api_key';
  static const _keyGroqApiKey = 'groq_api_key';
  static const _keySttProvider = 'stt_provider'; // auto | groq | gemini
  static const _keyTranslationProvider =
      'translation_provider'; // auto | gemini | groq | google
  static const _keyVoiceMode = 'voice_mode'; // auto | male | female
  static const _keyVoiceVolume = 'voice_volume';
  static const _keyOriginalVolume = 'original_volume';
  static const _keyOnboarding = 'onboarding_completed';
  static const _keyExportQuality = 'export_quality';
  static const _keyLanguage = 'language';
  static const _keyAutoSave = 'auto_save';
  static const _keyEnableNotifications = 'enable_notifications';

  bool _hasCompletedOnboarding = false;
  String _geminiApiKey = '';
  String _groqApiKey = '';
  String _sttProvider = 'auto';
  String _translationProvider = 'auto';
  String _voiceMode = 'auto';
  double _voiceVolume = 1.0;
  double _originalVolume = 0.12;
  String _exportQuality = 'high';
  final int _defaultWidth = 1920;
  final int _defaultHeight = 1080;
  final double _defaultFps = 30.0;
  String _language = 'km';
  bool _autoSave = true;
  bool _enableNotifications = true;

  static AppPreferences get instance => _instance ??= AppPreferences._();

  AppPreferences._();

  Future<void> init() async {
    _hasCompletedOnboarding = await _readBool(_keyOnboarding) ?? false;
    _geminiApiKey = await _readString(_keyGeminiApiKey) ?? '';
    _groqApiKey = await _readString(_keyGroqApiKey) ?? '';
    _sttProvider = await _readString(_keySttProvider) ?? 'auto';
    _translationProvider =
        await _readString(_keyTranslationProvider) ?? 'auto';
    _voiceMode = await _readString(_keyVoiceMode) ?? 'auto';
    _voiceVolume =
        double.tryParse(await _readString(_keyVoiceVolume) ?? '') ?? 1.0;
    _originalVolume =
        double.tryParse(await _readString(_keyOriginalVolume) ?? '') ?? 0.12;
    _exportQuality = await _readString(_keyExportQuality) ?? 'high';
    _language = await _readString(_keyLanguage) ?? 'km';
    _autoSave = await _readBool(_keyAutoSave) ?? true;
    _enableNotifications = await _readBool(_keyEnableNotifications) ?? true;
  }

  Future<void> setHasCompletedOnboarding(bool value) async {
    _hasCompletedOnboarding = value;
    await _writeBool(_keyOnboarding, value);
  }

  Future<bool> getHasCompletedOnboarding() async {
    return _hasCompletedOnboarding;
  }

  String get geminiApiKey => _geminiApiKey;
  Future<void> setGeminiApiKey(String key) async {
    _geminiApiKey = key.trim();
    await _writeString(_keyGeminiApiKey, _geminiApiKey);
  }

  String get groqApiKey => _groqApiKey;
  Future<void> setGroqApiKey(String key) async {
    _groqApiKey = key.trim();
    await _writeString(_keyGroqApiKey, _groqApiKey);
  }

  String get sttProvider => _sttProvider;
  Future<void> setSttProvider(String value) async {
    _sttProvider = value;
    await _writeString(_keySttProvider, value);
  }

  String get translationProvider => _translationProvider;
  Future<void> setTranslationProvider(String value) async {
    _translationProvider = value;
    await _writeString(_keyTranslationProvider, value);
  }

  /// `'auto'` (Piseth + Sreymom), `'male'` (Piseth only), `'female'` (Sreymom only).
  String get voiceMode => _voiceMode;
  Future<void> setVoiceMode(String value) async {
    _voiceMode = value;
    await _writeString(_keyVoiceMode, value);
  }

  double get voiceVolume => _voiceVolume;
  Future<void> setVoiceVolume(double value) async {
    _voiceVolume = value.clamp(0.1, 1.5);
    await _writeString(_keyVoiceVolume, _voiceVolume.toStringAsFixed(2));
  }

  double get originalVolume => _originalVolume;
  Future<void> setOriginalVolume(double value) async {
    _originalVolume = value.clamp(0.0, 1.0);
    await _writeString(_keyOriginalVolume, _originalVolume.toStringAsFixed(2));
  }

  bool get hasAnySttKey =>
      _groqApiKey.isNotEmpty || _geminiApiKey.isNotEmpty;

  String get exportQuality => _exportQuality;
  Future<void> setExportQuality(String quality) async {
    _exportQuality = quality;
    await _writeString(_keyExportQuality, quality);
  }

  String get language => _language;
  Future<void> setLanguage(String lang) async {
    _language = lang;
    await _writeString(_keyLanguage, lang);
  }

  bool get autoSave => _autoSave;
  Future<void> setAutoSave(bool value) async {
    _autoSave = value;
    await _writeBool(_keyAutoSave, value);
  }

  bool get enableNotifications => _enableNotifications;
  Future<void> setEnableNotifications(bool value) async {
    _enableNotifications = value;
    await _writeBool(_keyEnableNotifications, value);
  }

  int get defaultWidth => _defaultWidth;
  int get defaultHeight => _defaultHeight;
  double get defaultFps => _defaultFps;

  Future<String?> _readString(String key) async {
    try {
      return await _storage.read(key: key);
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeString(String key, String value) async {
    try {
      await _storage.write(key: key, value: value);
    } catch (_) {}
  }

  Future<bool?> _readBool(String key) async {
    try {
      final value = await _storage.read(key: key);
      return value == 'true';
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeBool(String key, bool value) async {
    try {
      await _storage.write(key: key, value: value.toString());
    } catch (_) {}
  }
}

final appPreferencesProvider = Provider((ref) => AppPreferences.instance);
