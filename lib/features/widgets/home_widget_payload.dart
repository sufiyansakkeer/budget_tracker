import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/currency/currency_formatter.dart';
import '../../core/dates/date_range_format.dart';
import '../../core/theme/app_colors_extension.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tone.dart';
import '../../core/theme/line_tokens.dart';
import '../../core/widgets/app_money.dart';
import '../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../dashboard/presentation/line/line_copy.dart';
import '../dashboard/presentation/line/not_running_copy.dart';
import '../dashboard/presentation/widgets/safe_to_spend_copy.dart';
import '../dashboard/presentation/widgets/spending_status.dart';
import '../settings/domain/entities/color_palette_entity.dart';
import '../../l10n/l10n.dart';

/// What the home-screen widget shows, worded and formatted by the app.
///
/// The native widgets (Android RemoteViews, iOS WidgetKit) only typeset
/// this. Every figure comes from the safe-to-spend engine and is formatted by
/// [AppMoney] and [SafeToSpendCopy] exactly as Home shows it, so the widget
/// never re-implements money rules (symbols, minor units, flooring of safe
/// amounts, right-to-left marks) and can never disagree with the app.
///
/// It is stored as one JSON string, so a widget redraw never reads half of
/// an update.
///
/// Shape (version 3):
/// ```
/// v, state ("ready" | "notStarted" | "ended" | "noBudget" | "error"),
/// asOf (yyyy-MM-dd), updatedAt,
/// colors {light, dark}: surface, ink, muted, track, accent, onAccent,
///   divider, positive, caution, critical, neutral (#AARRGGBB),
/// stale {title, body, short}: shown once the day has turned since [asOf],
/// ready only:
///   label, shortLabel, safe {text, spoken, sign, prefix, whole, fraction,
///   suffix}, status {label, tone} ("Amount may be high", caution, when
///   bills couldn't be read), today {progress, spentLabel, spent,
///   restLabel, rest, restTone?}, budget {name, daysLeft, left, progress,
///   tone}, summary
/// every other state: message {title, body, short, action?}
/// (`short` is the title for the smallest widget sizes; `action {label}`
/// takes the button's place and opens Home, where that action lives)
/// ```
abstract final class HomeWidgetPayload {
  /// Bumped when the shape changes incompatibly; the native widgets show
  /// their "open the app" state for a version they don't know.
  static const int version = 3;

  static final DateFormat _day = DateFormat('yyyy-MM-dd');

  /// The strings in the app's language (lib/l10n/); a background engine
  /// sets it first (`OutsideStrings.prepare`).
  static AppLocalizations get _t => L10n.current;

  static String encode(Map<String, Object?> payload) => jsonEncode(payload);

  /// The status when bills couldn't be read: Home's "Amount may be high".
  static String get mayBeHighLabel => _t.widgetMayBeHigh;

  /// Added to the spoken summary when bills couldn't be read.
  static String get billsUnavailableSentence => _t.widgetBillsUnavailable;

  /// The active budget's figures for [now]'s day.
  ///
  /// [budgetUtilization] is the domain's spent ÷ amount ratio, the same value
  /// Home's budget track draws.
  static Map<String, Object?> ready(
    SafeToSpendEntity e, {
    required double budgetUtilization,
    required DateTime now,
    required ColorPalette palette,
  }) {
    final tone = SafeToSpendStatusVisuals.toneOf(e.status);
    final over = e.overToday > 0;
    // How much of today's amount is used (full when there is nothing to
    // spend today but something was spent), for the widget's today bar.
    final todayUsed = e.dailySafeToSpend > 0
        ? e.todayDiscretionary / e.dailySafeToSpend
        : (e.todayDiscretionary > 0 ? 1.0 : 0.0);
    // Bills couldn't be read, so the amount leaves them out and may be
    // too high: the status says so in every size, as Home's "Bills
    // unavailable / Amount may be high" does.
    final billsUnavailable = !e.commitmentsAvailable;
    final summary = StringBuffer(
      _t.widgetSummary(
        SafeToSpendCopy.heroSemantics(e),
        SafeToSpendCopy.budgetLeftLine(e),
        SafeToSpendCopy.daysLeft(e).toLowerCase(),
      ),
    );
    if (billsUnavailable) summary.write(' $billsUnavailableSentence');

    return {
      ..._common('ready', now, palette),
      'label': _t.outsideSafeSpendingTitle,
      'shortLabel': _t.widgetSafeToday,
      'safe': _money(e.dailySafeToSpend, e.currency, floored: true),
      'status': billsUnavailable
          ? {'label': mayBeHighLabel, 'tone': AppTone.caution.name}
          : {'label': SafeToSpendCopy.statusLabel(e.status), 'tone': tone.name},
      'today': {
        'progress': _fraction(todayUsed),
        'spentLabel': _t.widgetSpentToday,
        'spent': SafeToSpendCopy.amount(e.todayDiscretionary, e.currency),
        'restLabel': over ? _t.widgetOverToday : _t.widgetLeftToday,
        'rest': over
            ? SafeToSpendCopy.amount(e.overToday, e.currency)
            : SafeToSpendCopy.safeAmount(e.remainingToday, e.currency),
        // Over today's amount is recoverable, so caution, never critical.
        if (over) 'restTone': AppTone.caution.name,
      },
      'budget': {
        'name': e.budgetName,
        'daysLeft': SafeToSpendCopy.daysLeft(e),
        'left': SafeToSpendCopy.budgetLeftLine(e),
        'progress': _fraction(budgetUtilization),
        'tone': e.availableBalance < 0
            ? AppTone.critical.name
            : AppTone.neutral.name,
      },
      'summary': CurrencyFormatter.forSpeech(summary.toString()),
    };
  }

  /// No budget is running today (none is active, or the active one has not
  /// started or has ended).
  static Map<String, Object?> noBudget({
    required DateTime now,
    required ColorPalette palette,
  }) => {
    ..._common('noBudget', now, palette),
    'message': {
      'title': _t.widgetNoBudgetTitle,
      'body': _t.widgetNoBudgetBody,
      'short': _t.tileNoBudget,
    },
  };

  /// The active budget starts later: Home's words for it ("December starts
  /// Tue 15 Dec", "₹1,000 a day from then, if nothing changes. Not for
  /// today."), then the budget that runs today, if one does.
  ///
  /// [firstDay] is its first day's figure, formatted as Home shows it, or
  /// null when it couldn't be worked out.
  static Map<String, Object?> notStarted({
    required String name,
    required DateTime start,
    required String? firstDay,
    RunningToday? running,
    required DateTime now,
    required ColorPalette palette,
  }) {
    final body = [
      firstDay == null
          ? NotRunningCopy.noneRunsToday
          : NotRunningCopy.aDayFromThen(firstDay),
      if (running != null) running.sentence,
    ].join(' ');
    return {
      ..._common('notStarted', now, palette),
      'message': {
        'title': NotRunningCopy.startsOn(name, start),
        'body': body,
        'short': [
          _t.tileStarts(AppDates.dayMonth(start)),
          if (running != null) running.short,
        ].join('\n'),
      },
    };
  }

  /// The active budget has ended: Home's "November ended Mon 30 Nov" and
  /// "December is ready to start.", then the budget that runs today, if
  /// one does. Its button is "Start December", which opens Home, where the
  /// one-tap start and its Undo are.
  static Map<String, Object?> ended({
    required String name,
    required DateTime end,
    required String next,
    RunningToday? running,
    required DateTime now,
    required ColorPalette palette,
  }) {
    final start = _t.widgetStart(next);
    return {
      ..._common('ended', now, palette),
      'message': {
        'title': NotRunningCopy.endedOn(name, end),
        'body': [
          _t.outsideSentenceEnd(NotRunningCopy.readyToStart(next)),
          if (running != null) running.sentence,
        ].join(' '),
        'short': start,
        'action': {'label': start},
      },
    };
  }

  /// Today's figures could not be worked out.
  static Map<String, Object?> error({
    required DateTime now,
    required ColorPalette palette,
  }) => {
    ..._common('error', now, palette),
    'message': {
      'title': _t.widgetErrorTitle,
      'body': _t.widgetErrorBody,
      'short': _t.widgetErrorShort,
    },
  };

  static Map<String, Object?> _common(
    String state,
    DateTime now,
    ColorPalette palette,
  ) => {
    'v': version,
    'state': state,
    'asOf': _day.format(now),
    'updatedAt': now.toIso8601String(),
    'stale': {
      'title': _t.tileStale,
      'body': _t.outsideOpenToSee,
      'short': _t.tileStale,
    },
    'colors': {
      'light': _colors(AppTheme.buildLightTheme(palette)),
      'dark': _colors(AppTheme.buildDarkTheme(palette)),
    },
  };

  static Map<String, Object?> _money(
    double amount,
    String currency, {
    bool floored = false,
  }) {
    final m = AppMoney.describe(amount, currency: currency, floored: floored);
    return {
      'text': m.parts.join(),
      'spoken': m.spoken,
      'sign': m.parts.sign,
      'prefix': m.parts.prefix,
      'whole': m.parts.whole,
      'fraction': m.parts.fraction,
      'suffix': m.parts.suffix,
    };
  }

  /// The palette's colours as the app ships them for one brightness: the
  /// card the widget's figure sits on (the app's card colour), its text, the
  /// track and the status tones.
  ///
  /// The accent and the critical tone follow the line tokens. The
  /// widget's Add button is filled tangerine with navy on it, like + in the
  /// dock: [LineTokens.action] (the spec's "Add (+), filled buttons"; the
  /// same colour as [LineTokens.brand] in light, the brighter of the two
  /// oranges in dark, where the line's darker brand would leave the button's
  /// label below AA) under [LineTokens.onBrand]. Critical is crimson
  /// ([LineTokens.over]), the colour kept for over.
  static Map<String, String> _colors(ThemeData theme) {
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AppColorTokens>()!;
    final line = theme.extension<LineTokens>()!;
    return {
      'surface': _hex(tokens.card),
      'ink': _hex(scheme.onSurface),
      'muted': _hex(tokens.textSecondary),
      'track': _hex(scheme.surfaceContainerHighest),
      'accent': _hex(line.action),
      'onAccent': _hex(line.onBrand),
      'divider': _hex(tokens.divider),
      for (final tone in const [
        AppTone.positive,
        AppTone.caution,
        AppTone.neutral,
      ])
        tone.name: _hex(tokens.tone(tone).accent),
      AppTone.critical.name: _hex(line.over),
    };
  }

  static double _fraction(double value) =>
      value.isFinite ? value.clamp(0.0, 1.0).toDouble() : 0.0;

  static String _hex(Color c) =>
      '#${c.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase()}';
}

/// A budget that runs today while the active one doesn't, as Home's
/// "Running today" row names it.
class RunningToday {
  final String name;
  final double daily;
  final String currency;

  const RunningToday({
    required this.name,
    required this.daily,
    required this.currency,
  });

  /// "Personal runs today: ₹170.90 safe today."
  String get sentence =>
      NotRunningCopy.runsToday(name, LineCopy.safeFull(daily, currency));

  /// "Personal ₹170": whole units, floored, for the smallest sizes.
  String get short {
    final parts = AppMoney.describe(
      daily,
      currency: currency,
      floored: true,
    ).parts;
    return '$name ${parts.sign}${parts.prefix}${parts.whole}${parts.suffix}';
  }
}
