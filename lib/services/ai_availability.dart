/// Whether the on-device Gemini client was set up at launch.
///
/// The key is read from `lib/.env`, which is not bundled as an asset, so
/// release builds normally have no key: AI features must check this and hide
/// themselves instead of showing canned text. The long-term fix is to call
/// Gemini from a backend (e.g. a Firebase Function) so no key ships in the app.
class AiAvailability {
  AiAvailability._();

  static bool geminiReady = false;
}
