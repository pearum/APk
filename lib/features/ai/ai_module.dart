import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_palette.dart';
import '../../../services/ai/free_ai_service.dart';
import '../../../services/gemini/gemini_service.dart';
import '../../../services/storage/app_preferences.dart';

class AIModule {
  static final AIModule _instance = AIModule._();
  factory AIModule() => _instance;
  AIModule._();

  bool _isInitialized = false;

  Future<void> initialize(String apiKey) async {
    final trimmed = apiKey.trim();
    if (trimmed.isEmpty) {
      _isInitialized = false;
      throw Exception('Please enter a Gemini API key.');
    }
    GeminiService().initialize(trimmed);
    final response = await GeminiService().translateText('Hello', 'English');
    if (response.trim().isEmpty) {
      _isInitialized = false;
      throw Exception('Empty response from Gemini');
    }
    _isInitialized = true;
    await AppPreferences.instance.setGeminiApiKey(trimmed);
  }

  /// Loads saved free keys WITHOUT wiping valid keys when the phone starts offline.
  Future<void> initializeFromStorage() async {
    final geminiKey = AppPreferences.instance.geminiApiKey;
    if (geminiKey.isNotEmpty) {
      GeminiService().initialize(geminiKey);
      _isInitialized = true;
    } else {
      _isInitialized = false;
    }
  }

  bool get isInitialized =>
      _isInitialized || AppPreferences.instance.hasAnySttKey;

  Future<String> generateAutoCaptions(String audioPath) async {
    if (!GeminiService().isInitialized) {
      final key = AppPreferences.instance.geminiApiKey;
      if (key.isEmpty) {
        throw Exception('Please add your free Gemini or Groq API key in AI Settings.');
      }
      GeminiService().initialize(key);
    }
    final captions = await GeminiService().generateCaptions(audioPath);
    return captions
        .map((c) => '${c.startTime}-${c.endTime}: ${c.text}')
        .join('\n');
  }

  Future<String> translateCaptions(String text, String targetLanguage) async {
    if (GeminiService().isInitialized) {
      return GeminiService().translateText(text, targetLanguage);
    }
    return FreeAiService().googleTranslateSingle(
      text,
      targetLangCode: targetLanguage.toLowerCase() == 'khmer' ? 'km' : 'en',
    );
  }

  Future<String> enhanceCaption(String text) async {
    if (!GeminiService().isInitialized) {
      throw Exception('Gemini AI not initialized.');
    }
    return GeminiService().enhanceText(text);
  }

  List<String> getSupportedLanguages() => const [
        'km', 'en', 'es', 'fr', 'de', 'it', 'pt', 'zh', 'ja', 'ko', 'ru', 'ar', 'hi', 'vi',
      ];

  Map<String, String> getLanguageNames() => const {
        'km': 'Khmer',
        'en': 'English',
        'es': 'Spanish',
        'fr': 'French',
        'de': 'German',
        'it': 'Italian',
        'pt': 'Portuguese',
        'zh': 'Chinese',
        'ja': 'Japanese',
        'ko': 'Korean',
        'ru': 'Russian',
        'ar': 'Arabic',
        'hi': 'Hindi',
        'vi': 'Vietnamese',
      };
}

class AISettingsScreen extends ConsumerStatefulWidget {
  const AISettingsScreen({super.key});

  @override
  ConsumerState<AISettingsScreen> createState() => _AISettingsScreenState();
}

class _AISettingsScreenState extends ConsumerState<AISettingsScreen> {
  final _groqKeyController = TextEditingController();
  final _geminiKeyController = TextEditingController();
  bool _obscureGroq = true;
  bool _obscureGemini = true;
  bool _isTesting = false;
  String _statusText = '';
  bool _statusOk = false;

  late String _sttProvider;
  late String _translationProvider;
  late String _voiceMode;

  @override
  void initState() {
    super.initState();
    final prefs = AppPreferences.instance;
    _groqKeyController.text = prefs.groqApiKey;
    _geminiKeyController.text = prefs.geminiApiKey;
    _sttProvider = prefs.sttProvider;
    _translationProvider = prefs.translationProvider;
    _voiceMode = prefs.voiceMode;
  }

  @override
  void dispose() {
    _groqKeyController.dispose();
    _geminiKeyController.dispose();
    super.dispose();
  }

  Future<void> _saveAndTest() async {
    setState(() {
      _isTesting = true;
      _statusText = 'កំពុងរក្សាទុក និងសាកល្បង Free API Keys...';
      _statusOk = true;
    });

    final prefs = AppPreferences.instance;
    final groqKey = _groqKeyController.text.trim();
    final geminiKey = _geminiKeyController.text.trim();

    await prefs.setGroqApiKey(groqKey);
    await prefs.setGeminiApiKey(geminiKey);
    await prefs.setSttProvider(_sttProvider);
    await prefs.setTranslationProvider(_translationProvider);
    await prefs.setVoiceMode(_voiceMode);

    final notes = <String>[];
    bool anyOk = false;
    bool anyFail = false;

    if (groqKey.isNotEmpty) {
      try {
        final ok = await FreeAiService().testGroqApiKey(groqKey);
        if (ok) {
          notes.add('✓ Groq Free API: ភ្ជាប់ជោគជ័យ (Whisper large-v3 + LLM)');
          anyOk = true;
        } else {
          notes.add('✗ Groq Free API: Key មិនត្រឹមត្រូវ');
          anyFail = true;
        }
      } catch (e) {
        notes.add('✗ Groq Free API: $e');
        anyFail = true;
      }
    }

    if (geminiKey.isNotEmpty) {
      try {
        await AIModule().initialize(geminiKey);
        notes.add(
          '✓ Gemini Free API: ភ្ជាប់ជោគជ័យ (${GeminiService().activeModelName})',
        );
        anyOk = true;
      } catch (e) {
        notes.add('✗ Gemini Free API: $e');
        anyFail = true;
      }
    }

    notes.add('✓ Google Translate Free (gtx): ប្រើបានដោយគ្មាន Key');
    notes.add(
      '✓ Edge-TTS: ${AppConstants.voicePisethLabel} & ${AppConstants.voiceSreymomLabel} (ឥតគិតថ្លៃ)',
    );

    if (!mounted) return;
    setState(() {
      _isTesting = false;
      _statusText = notes.join('\n');
      _statusOk = !anyFail && (anyOk || (groqKey.isEmpty && geminiKey.isEmpty));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Free AI Settings')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Info Banner
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppPalette.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppPalette.primary.withValues(alpha: 0.35),
                ),
              ),
              child: const Text(
                'ប្រព័ន្ធប្រើតែ Free API Keys ប៉ុណ្ណោះ!\n'
                '• Groq Free Key (console.groq.com): បំប្លែងសម្លេង Whisper large-v3 លឿន\n'
                '• Gemini Free Key (aistudio.google.com): បកប្រែខ្មែរតាមសាច់រឿង + ចាប់តួប្រុស/ស្រី\n'
                '• សម្លេង ពិសិដ្ឋ & ស្រីមុំ (Edge-TTS): ឥតគិតថ្លៃ គ្មាន Key ទេ!',
                style: TextStyle(
                  color: AppPalette.textPrimary,
                  fontSize: 12.5,
                  height: 1.45,
                ),
              ),
            ),
            const SizedBox(height: 18),

            // Groq Free API Key
            const Text(
              'Groq API Key (Free — Whisper large-v3 + Fast LLM)',
              style: TextStyle(
                color: AppPalette.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _groqKeyController,
              obscureText: _obscureGroq,
              decoration: InputDecoration(
                hintText: 'gsk_... (យក Free ពី console.groq.com)',
                filled: true,
                fillColor: AppPalette.surfaceHigher,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscureGroq ? Icons.visibility : Icons.visibility_off,
                    size: 20,
                  ),
                  onPressed: () => setState(() => _obscureGroq = !_obscureGroq),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Gemini Free API Key
            const Text(
              'Gemini API Key (Free — STT + Story Translation)',
              style: TextStyle(
                color: AppPalette.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _geminiKeyController,
              obscureText: _obscureGemini,
              decoration: InputDecoration(
                hintText: 'AIza... (យក Free ពី aistudio.google.com)',
                filled: true,
                fillColor: AppPalette.surfaceHigher,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscureGemini ? Icons.visibility : Icons.visibility_off,
                    size: 20,
                  ),
                  onPressed: () =>
                      setState(() => _obscureGemini = !_obscureGemini),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Provider Selectors
            _buildDropdown(
              label: 'Speech-to-Text Engine (បំប្លែងសម្លេង -> អក្សរ)',
              value: _sttProvider,
              items: const {
                'auto': 'Auto (Groq Whisper បើមាន Key -> Gemini)',
                'groq': 'Groq Free (Whisper large-v3)',
                'gemini': 'Gemini Free (gemini-2.5-flash)',
              },
              onChanged: (v) => setState(() => _sttProvider = v),
            ),
            const SizedBox(height: 14),
            _buildDropdown(
              label: 'Translation Engine (បកប្រែភាសាខ្មែរ)',
              value: _translationProvider,
              items: const {
                'auto': 'Auto (Gemini -> Groq -> Google Free)',
                'gemini': 'Gemini Free (បកតាមសាច់រឿង)',
                'groq': 'Groq Free LLM (លឿន + បកតាមសាច់រឿង)',
                'google': 'Google Translate Free (គ្មាន Key)',
              },
              onChanged: (v) => setState(() => _translationProvider = v),
            ),
            const SizedBox(height: 14),
            _buildDropdown(
              label: 'Khmer AI Voice (សម្លេង AI ខ្មែរ)',
              value: _voiceMode,
              items: const {
                'auto': 'Auto (ពិសិដ្ឋ + ស្រីមុំ ស្វ័យប្រវត្តិ)',
                'male': 'ពិសិដ្ឋ (km-KH-PisethNeural) តែមួយ',
                'female': 'ស្រីមុំ (km-KH-SreymomNeural) តែមួយ',
              },
              onChanged: (v) => setState(() => _voiceMode = v),
            ),
            const SizedBox(height: 20),

            if (_statusText.isNotEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppPalette.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: (_statusOk ? AppPalette.success : AppPalette.error)
                        .withValues(alpha: 0.45),
                  ),
                ),
                child: Text(
                  _statusText,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.45,
                    color: _statusOk ? AppPalette.success : AppPalette.error,
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isTesting ? null : _saveAndTest,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppPalette.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isTesting
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Save & Test Free APIs',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDropdown({
    required String label,
    required String value,
    required Map<String, String> items,
    required ValueChanged<String> onChanged,
  }) {
    final safeValue = items.containsKey(value) ? value : items.keys.first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppPalette.textSecondary,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: AppPalette.surfaceHigher,
            borderRadius: BorderRadius.circular(10),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: safeValue,
              isExpanded: true,
              dropdownColor: AppPalette.surfaceHigher,
              items: items.entries
                  .map(
                    (e) => DropdownMenuItem(
                      value: e.key,
                      child: Text(
                        e.value,
                        style: const TextStyle(
                          color: AppPalette.textPrimary,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) onChanged(v);
              },
            ),
          ),
        ),
      ],
    );
  }
}
