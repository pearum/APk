class AppConstants {
  AppConstants._();

  static const String appName = 'TrabekPrey AI Dub';
  static const String appVersion = '1.1.0';
  static const String defaultOutputPath = '/exports';
  static const int notificationId = 1001;
  static const int maxRecentProjects = 20;
  static const double defaultZoomLevel = 1.0;
  static const double minZoomLevel = 0.5;
  static const double maxZoomLevel = 10.0;

  // ---- Free Cloud AI APIs (Zero Paid Keys Required) ----
  /// Primary Gemini free-tier model + automatic fallbacks.
  static const String geminiModelName = 'gemini-2.5-flash';
  static const List<String> geminiFallbackModels = [
    'gemini-2.5-flash',
    'gemini-2.0-flash',
    'gemini-2.5-flash-lite',
  ];

  /// Max inline upload size accepted by Gemini free API (keep headroom below ~20 MB).
  static const int geminiMaxInlineBytes = 19 * 1024 * 1024;

  /// Groq Cloud free-tier OpenAI-compatible endpoints.
  static const String groqSttUrl =
      'https://api.groq.com/openai/v1/audio/transcriptions';
  static const String groqChatUrl =
      'https://api.groq.com/openai/v1/chat/completions';
  static const String groqWhisperModel = 'whisper-large-v3';
  static const String groqWhisperFallbackModel = 'whisper-large-v3-turbo';
  static const int groqMaxUploadBytes = 24 * 1024 * 1024;
  static const List<String> groqTranslateModels = [
    'llama-3.3-70b-versatile',
    'qwen/qwen3-32b',
    'llama-3.1-8b-instant',
  ];

  // ---- Pure Khmer AI Voices (ONLY Piseth & Sreymom, natural +0Hz pitch) ----
  static const String voicePisethId = 'km-KH-PisethNeural';
  static const String voiceSreymomId = 'km-KH-SreymomNeural';
  static const String voicePisethLabel = 'ពិសិដ្ឋ (Piseth)';
  static const String voiceSreymomLabel = 'ស្រីមុំ (Sreymom)';
}
