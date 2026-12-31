import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/contrast.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../budget/domain/entities/safe_to_spend/commitment_occurrence.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_input.dart';
import '../../../budget/domain/services/budget_calculation_service.dart';
import '../../../budget/domain/services/safe_to_spend_calculator.dart';
import '../../../budget/presentation/widgets/budget_track.dart';
import '../../../dashboard/presentation/line/coming_up.dart';
import '../../../dashboard/presentation/line/home_figure.dart';
import '../../../dashboard/presentation/line/line_copy.dart';
import '../../../dashboard/presentation/line/line_geometry.dart';
import '../../../dashboard/presentation/line/line_row.dart';
import '../../../dashboard/presentation/line/line_stop.dart';
import '../../../dashboard/presentation/line/today_block.dart';
import '../../domain/entities/color_palette_entity.dart';
import '../../domain/entities/theme_mode_entity.dart';
import '../../../../l10n/l10n.dart';

/// The example Today the palette page tries a look on: a ₹30,000 budget
/// of 30 days, on its 9th day, with ₹300 spent today (₹60, ₹120, ₹120),
/// ₹6,000 in all, Electricity ₹1,850 and Water ₹350 set aside, ₹1,000 kept
/// aside and a ₹2,000 savings goal. Every figure comes from the Safe to
/// Spend engine ([SafeToSpendCalculator]), as Home's do: ₹868.18 today,
/// ₹568.18 left. The days move with the clock so the dates read as near.
class PalettePreviewWorld {
  final SafeToSpendEntity entity;
  final List<LineExpense> expenses;
  final ComingUpItem bill;

  const PalettePreviewWorld._(this.entity, this.expenses, this.bill);

  static const String currency = 'INR';

  factory PalettePreviewWorld.at(DateTime now) {
    final today = now.dateOnly;
    final start = today.addDays(-8);
    final electricity = CommitmentOccurrence(
      billId: 'electricity',
      title: L10n.current.paletteSampleElectricity,
      amount: 1850,
      dueDate: today.addDays(6),
    );
    final water = CommitmentOccurrence(
      billId: 'water',
      title: L10n.current.paletteSampleWater,
      amount: 350,
      dueDate: today.addDays(11),
    );
    final entity = SafeToSpendCalculator(BudgetCalculationService()).calculate(
      SafeToSpendInput(
        budgetId: 'preview',
        budgetName: L10n.current.paletteSampleBudget,
        currency: currency,
        startDate: start,
        endDate: start.addDays(29),
        today: today,
        budgetAmount: 30000,
        periodSpent: 6000,
        todaySpent: 300,
        commitments: [electricity, water],
        reservedAmount: 1000,
        savingsTarget: 2000,
      ),
    );
    return PalettePreviewWorld._(
      entity,
      [
        (id: 'tea', title: L10n.current.paletteSampleTea, amount: 60),
        (id: 'lunch', title: L10n.current.paletteSampleLunch, amount: 120),
        (id: 'auto', title: L10n.current.paletteSampleAuto, amount: 120),
      ],
      ComingUpItem(
        kind: LineStopKind.bill,
        title: electricity.title,
        amount: electricity.amount,
        day: electricity.dueDate,
        id: electricity.billId,
      ),
    );
  }
}

/// The themes the app builds for each palette and brightness, built once.
abstract final class PaletteLooks {
  static final Map<(ColorPalette, Brightness), ThemeData> _themes = {};

  static ThemeData theme(ColorPalette palette, Brightness brightness) =>
      _themes.putIfAbsent(
        (palette, brightness),
        () => brightness == Brightness.light
            ? AppTheme.buildLightTheme(palette)
            : AppTheme.buildDarkTheme(palette),
      );

  static LineTokens line(ColorPalette palette, Brightness brightness) =>
      theme(palette, brightness).extension<LineTokens>()!;

  /// The brightness [mode] shows on a phone set to [platform].
  static Brightness brightnessOf(AppThemeMode mode, Brightness platform) =>
      switch (mode) {
        AppThemeMode.light => Brightness.light,
        AppThemeMode.dark => Brightness.dark,
        AppThemeMode.system => platform,
      };

  /// The money colour the line is closest to, when a person could mistake
  /// one for the other at a glance (under [Contrast.distinct]), with the
  /// shape that still tells them apart (spec §1.5); null when every money
  /// colour stands apart from the line.
  static String? closeNote(ColorPalette palette, Brightness brightness) {
    final l = line(palette, brightness);
    final t = L10n.current;
    final pairs = [
      (l.spent, t.paletteColourSpent, t.paletteShapeSpent),
      (l.bills, t.paletteColourBills, t.paletteShapeBills),
      (l.kept, t.paletteColourKept, t.paletteShapeKept),
      (l.savings, t.paletteColourSavings, t.paletteShapeSavings),
      (l.over, t.paletteColourOver, t.paletteShapeOver),
    ];
    (Color, String, String)? closest;
    var nearest = double.infinity;
    for (final p in pairs) {
      final d = Contrast.deltaE(l.brand, p.$1);
      if (d < nearest) {
        nearest = d;
        closest = p;
      }
    }
    if (closest == null || nearest >= Contrast.distinct) return null;
    final name = paletteOptions.firstWhere((o) => o.palette == palette).label;
    final mode = brightness == Brightness.light
        ? t.themeLightWord
        : t.themeDarkWord;
    return t.paletteCloseNote(mode, name, closest.$2, closest.$3);
  }
}

/// "Preview, until you tap Use": the band that stays at the top of the
/// preview while it scrolls, on the preview's ground with a hairline under
/// it, so content passes cleanly beneath it. While [comparing], it names the
/// two sides instead: the tried palette at the start and the one in use at
/// the end.
class PalettePreviewBand extends StatelessWidget {
  static String get text => L10n.current.palettePreviewBand;

  final bool comparing;
  final String tried;
  final String yours;

  const PalettePreviewBand({
    super.key,
    this.comparing = false,
    this.tried = '',
    this.yours = '',
  });

  /// Its height at [scale] (text capped at 130 %, as the preview's words).
  static double heightAt(TextScaler scaler) =>
      12 + math.min(scaler.scale(13), 13 * 1.3) * 1.35 + 1;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = LineType.meta.copyWith(
      fontWeight: FontWeight.w600,
      color: theme.colorScheme.onSurfaceVariant,
    );
    final side = style.copyWith(
      fontWeight: FontWeight.w700,
      color: theme.colorScheme.onSurface,
    );
    Widget words(String text, TextStyle style) =>
        Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: style);
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          border: Border(bottom: BorderSide(color: context.line.hair)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
          // The old words are out in 60 ms before the new ones come (80 ms).
          child: AnimatedSwitcher(
            duration: AppMotion.respectReducedMotion(
              context,
              const Duration(milliseconds: 140),
            ),
            switchInCurve: const Interval(60 / 140, 1),
            switchOutCurve: const Interval(80 / 140, 1),
            // Unkeyed, unlike the default: going back mid-fade shows a child twice.
            transitionBuilder: (child, animation) =>
                FadeTransition(opacity: animation, child: child),
            layoutBuilder: (current, previous) => Stack(
              fit: StackFit.passthrough,
              children: [...previous, ?current],
            ),
            child: comparing
                ? Row(
                    key: const ValueKey('sides'),
                    children: [
                      Expanded(child: words(tried, side)),
                      const SizedBox(width: 12),
                      words(L10n.current.paletteYoursNow(yours), side),
                    ],
                  )
                : KeyedSubtree(
                    key: const ValueKey('preview'),
                    child: words(text, style),
                  ),
          ),
        ),
      ),
    );
  }
}

/// Today as Home draws it, in whatever theme encloses it: the figure and
/// its status, the map (platform, bracket and "₹568.18 left today"), a
/// Coming up row with its bill square, the This budget track with its
/// money shapes, and a slim dock whose + is drawn outlined in the action
/// colour (a picture, so the page's Use stays its one filled action).
///
/// Built from Home's own widgets on [world]; a picture only: pointer and
/// semantics are off, and one label says what it shows. Without
/// [semanticsLabel] it says nothing, as a copy under another one.
class PaletteTodayPreview extends StatelessWidget {
  final PalettePreviewWorld world;
  final String? semanticsLabel;

  /// Keeps the drawn page when the widget around it changes.
  final Key? bodyKey;

  const PaletteTodayPreview({
    super.key,
    required this.world,
    required this.semanticsLabel,
    this.bodyKey,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final said = semanticsLabel != null;
    return Semantics(
      container: said,
      image: said ? true : null,
      label: semanticsLabel,
      child: ExcludeSemantics(
        child: IgnorePointer(
          child: RepaintBoundary(
            key: bodyKey,
            child: ColoredBox(
              color: theme.scaffoldBackgroundColor,
              child: DefaultTextStyle.merge(
                style: TextStyle(color: theme.colorScheme.onSurface),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
                      child: _Today(world: world),
                    ),
                    const SizedBox(height: 10),
                    const _SlimDock(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The preview's body, laid out at the width it is given, as Home lays
/// out its map.
class _Today extends StatelessWidget {
  final PalettePreviewWorld world;

  const _Today({required this.world});

  @override
  Widget build(BuildContext context) {
    final e = world.entity;
    return LayoutBuilder(
      builder: (context, constraints) {
        final g = LineGeometry.map(
          rowWidth: constraints.maxWidth,
          safe: e.dailySafeToSpend,
          spentInOrder: [for (final x in world.expenses) (x.id, x.amount)],
          daysAfterToday: math.max(0, e.remainingDays - 1),
          today: e.today,
        );
        final copy = LineCopy.of(
          e,
          g,
          currencyCode: e.currency,
          expenses: world.expenses,
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              children: [
                HomeFigure(
                  figure: copy.figure,
                  word: context.l10n.paletteTodayWord,
                ),
                if (copy.status != null)
                  LineStatusChip(label: copy.status!, status: e.status),
              ],
            ),
            const SizedBox(height: 6),
            LineRow(geometry: g, copy: copy, shapesOnly: true),
            const SizedBox(height: 12),
            Divider(height: 1, color: context.line.hair),
            ComingUpRow(item: world.bill, entity: e),
            HomeSectionHeading(title: context.l10n.paletteThisBudget),
            const SizedBox(height: 8),
            BudgetTrack(
              budget: e.budgetAmount,
              spent: e.periodSpent,
              bills: e.upcomingCommitments,
              kept: e.reservedAmount ?? 0,
              savings: e.remainingSavingsTarget ?? 0,
              free: e.freeToSpend,
              shortfall: e.shortfall,
              billsAvailable: e.commitmentsAvailable,
              currency: e.currency,
            ),
          ],
        );
      },
    );
  }
}

/// The dock in miniature: four slots as short bars and the + as an
/// outlined ring in the action colour, on the bar's ground with its
/// hairline.
class _SlimDock extends StatelessWidget {
  const _SlimDock();

  @override
  Widget build(BuildContext context) {
    final line = context.line;
    Widget slot() => Container(
      width: 16,
      height: 4,
      decoration: BoxDecoration(
        color: line.track,
        borderRadius: BorderRadius.circular(2),
      ),
    );
    return SizedBox(
      height: 30,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: line.navBg,
          border: Border(top: BorderSide(color: line.hair)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            slot(),
            slot(),
            Transform.translate(
              offset: const Offset(0, -8),
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: line.navBg,
                  shape: BoxShape.circle,
                  border: Border.all(color: line.action, width: 2),
                ),
                child: Icon(Icons.add, size: 16, color: line.action),
              ),
            ),
            slot(),
            slot(),
          ],
        ),
      ),
    );
  }
}
