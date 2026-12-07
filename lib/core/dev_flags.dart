/// Two build-time switches, and nothing else.
///
/// Onboarding is not one of them: it runs once, is saved, and every later
/// launch opens home. Settings → Start again brings the welcome page back.
abstract final class DevFlags {
  /// Let the voice guide speak.
  ///
  /// Off by default during development: a screen that talks every ten seconds
  /// while you are reading a stack trace is its own kind of punishment.
  static const bool voiceEnabled = false;

  /// Show the "Demo" link on the patient menu: fire the dose alarm now, or
  /// in fifteen seconds so it can be watched waking a locked phone.
  ///
  /// On for the hackathon build. **Turn it off for a store build**: it lets
  /// anyone ring an alarm on demand, and a patient has no use for it.
  static const bool demoTools = true;
}
