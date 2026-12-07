/// Central place for all AI-related settings.
///
/// Why a separate file? Model names change often (new Gemini versions are
/// released regularly). Keeping them here means you upgrade by editing ONE
/// line instead of hunting through the codebase.
abstract final class AiConfig {
  /// The Gemini model used for image understanding.
  /// "flash-lite" models are fast and cheap, which suits a scanner app.
  static const String visionModel = 'gemini-3.5-flash-lite';

  /// Lower temperature = more consistent, factual answers.
  /// (0.0 = deterministic, 2.0 = very creative). Classification wants low.
  static const double temperature = 0.2;

  /// Maximum number of objects we ask the model to return.
  static const int maxObjects = 5;
}
