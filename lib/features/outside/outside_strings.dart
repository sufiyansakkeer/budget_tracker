/// The language the surfaces outside the app speak (widget, notifications,
/// shortcuts, tile), where no screen sets it.
///
/// ```dart
/// await OutsideStrings.prepare(); // before building a payload or a post
/// ```
///
/// On screen, `L10nScope` keeps `L10n.current` in the language
/// MaterialApp resolved. A background engine (the home_widget worker, the
/// notification isolate) has no screen, and the app has none until its
/// first frame, so `L10n.current` would stay English there. [prepare]
/// reads Settings → Language (`appLanguage` in the settings table) and
/// sets `L10n.current` to it; "System" follows the phone's languages, as
/// MaterialApp does, English when the app doesn't speak any of them.
library;

import 'dart:developer' as developer;
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';

import '../../l10n/l10n.dart';
import '../settings/domain/entities/app_language.dart';
import '../settings/domain/repository/settings_repository.dart';

abstract final class OutsideStrings {
  /// The locale [language] speaks: its own, or for [AppLanguage.system]
  /// the first of [phone] (the phone's languages, in order) the app
  /// supports, resolved as MaterialApp resolves it.
  static Locale resolve(AppLanguage language, {List<Locale>? phone}) {
    final chosen = language.locale;
    if (chosen != null) return chosen;
    return basicLocaleListResolution(
      phone ?? PlatformDispatcher.instance.locales,
      L10n.supportedLocales,
    );
  }

  /// The strings [language] speaks.
  static AppLocalizations of(AppLanguage language, {List<Locale>? phone}) =>
      lookupAppLocalizations(resolve(language, phone: phone));

  /// Sets `L10n.current` to the stored language where no screen keeps it
  /// ([screenKeepsStrings] false). [language] reads the stored choice
  /// (tests); by default the registered [SettingsRepository]'s. Does
  /// nothing when there is none, and never throws: the words then stay as
  /// they were.
  static Future<void> prepare({
    Future<AppLanguage> Function()? language,
  }) async {
    if (screenKeepsStrings()) return;
    final read = language ?? _stored;
    if (read == null) return;
    try {
      L10n.current = of(await read());
    } catch (e) {
      developer.log(
        '[Outside] Could not read the app language: $e',
        name: 'Outside',
      );
    }
  }

  /// Whether a screen (`L10nScope` under MaterialApp) keeps `L10n.current`
  /// in step: the app, or the outside window, once their first frame is
  /// built. Replaced in tests.
  @visibleForTesting
  static bool Function() screenKeepsStrings = _hasScreen;

  static bool _hasScreen() {
    try {
      return WidgetsBinding.instance.rootElement != null;
    } catch (_) {
      // No binding: no screen.
      return false;
    }
  }

  static Future<AppLanguage> Function()? get _stored {
    final getIt = GetIt.instance;
    if (!getIt.isRegistered<SettingsRepository>()) return null;
    return () async =>
        (await getIt<SettingsRepository>().loadSettings()).language;
  }
}
