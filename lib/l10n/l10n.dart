import 'package:flutter/widgets.dart';

import 'app_localizations.dart';

export 'app_localizations.dart';

/// The app's strings in the language it is shown in (lib/l10n/README.md).
///
/// Widgets read them with [L10nContext.l10n]. The copy classes
/// (`HomeCopy`, `AddCopy` …) are called without a [BuildContext], from
/// widgets, notices and tests alike, so they read [current], which
/// [L10nScope] keeps in step with the locale MaterialApp resolved.
abstract final class L10n {
  /// English: the template, and the fallback for a phone language the app
  /// doesn't speak.
  static final AppLocalizations english = lookupAppLocalizations(
    const Locale('en'),
  );

  /// The strings of the language on screen; English until [L10nScope]
  /// first builds (and in tests that don't set a locale).
  static AppLocalizations current = english;

  static const List<LocalizationsDelegate<dynamic>> delegates =
      AppLocalizations.localizationsDelegates;

  static const List<Locale> supportedLocales =
      AppLocalizations.supportedLocales;
}

extension L10nContext on BuildContext {
  /// The strings for this part of the tree. Without the app's delegate
  /// (a widget test's bare MaterialApp) it falls back to [L10n.current].
  AppLocalizations get l10n =>
      Localizations.of<AppLocalizations>(this, AppLocalizations) ??
      L10n.current;
}

/// Sits right under MaterialApp (its `builder`): sets [L10n.current] to the
/// resolved language before anything below builds. When the language
/// changes (Settings → Language), it rebuilds every widget below once, as
/// the copy classes are read without a dependency on [Localizations]. The
/// state of the screens (the route, scroll positions, an open sheet) is
/// kept.
class L10nScope extends StatefulWidget {
  final Widget child;

  const L10nScope({super.key, required this.child});

  @override
  State<L10nScope> createState() => _L10nScopeState();
}

class _L10nScopeState extends State<L10nScope> {
  /// The scopes on screen, oldest first (the app's, and the lock screen's
  /// or the outside window's own MaterialApp). One leaving hands
  /// [L10n.current] back to the newest that stays.
  static final List<_L10nScopeState> _live = [];

  String? _shown;
  AppLocalizations? _strings;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final strings = Localizations.of<AppLocalizations>(
      context,
      AppLocalizations,
    );
    if (strings == null) return;
    if (!_live.contains(this)) _live.add(this);
    _strings = strings;
    L10n.current = strings;
    final changed = _shown != null && _shown != strings.localeName;
    _shown = strings.localeName;
    // Marking descendants dirty is allowed while this element builds.
    if (changed) (context as Element).visitChildren(_rebuild);
  }

  static void _rebuild(Element element) {
    element
      ..markNeedsBuild()
      ..visitChildren(_rebuild);
  }

  @override
  void dispose() {
    _live.remove(this);
    L10n.current = _live.isEmpty
        ? L10n.english
        : (_live.last._strings ?? L10n.english);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
