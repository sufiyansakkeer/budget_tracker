import 'dart:ui';

/// The language Settings → Language chose: the phone's own (when the app
/// speaks it, English otherwise), or one of the app's languages.
enum AppLanguage {
  system(null),
  english('en'),
  arabic('ar'),
  hindi('hi');

  /// The locale's language code; null follows the phone.
  final String? code;

  const AppLanguage(this.code);

  /// What MaterialApp's `locale` is set to; null follows the phone.
  Locale? get locale => code == null ? null : Locale(code!);

  /// The language's name in itself, the same whatever language the app is
  /// in ("English", "العربية", "हिन्दी"); null for [system], which is said
  /// in the app's language.
  String? get nativeName => switch (this) {
    AppLanguage.system => null,
    AppLanguage.english => 'English',
    AppLanguage.arabic => 'العربية',
    AppLanguage.hindi => 'हिन्दी',
  };

  /// Parses a stored value; anything unknown follows the phone.
  static AppLanguage fromString(String? value) => AppLanguage.values.firstWhere(
    (l) => l.name == value,
    orElse: () => AppLanguage.system,
  );
}
