import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/app_page_body.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../dashboard/presentation/line/line_copy.dart';
import '../../domain/entities/color_palette_entity.dart';
import '../../domain/entities/theme_mode_entity.dart';
import '../bloc/theme/theme_bloc.dart';
import '../bloc/theme/theme_event.dart';
import '../widgets/palette_compare.dart';
import '../widgets/palette_preview.dart';
import '../widgets/theme_selector.dart';
import '../../../../l10n/l10n.dart';

/// Theme and palette (spec): the page is Today itself, at full size, in
/// the palette and theme being tried, with a chooser docked under it (six
/// palette chips, the Theme segment) and one filled button. Nothing
/// changes until Use; Back leaves the look as it was.
///
/// The preview is Home's own widgets inside the tried theme
/// ([PaletteTodayPreview]). A chip tap runs an edge across it that leaves
/// the new colours behind, and a handle pulls the edge back to compare
/// them with the palette in use ([PaletteComparePreview]); a segment tap
/// swaps its colours in one frame (colours never animate). The chooser
/// stays in the look the app uses now. When the tried line sits close to a money colour (under
/// [Contrast.distinct]), a note under the Theme segment names the pair and
/// the shape that still tells them apart.
class PaletteSelectionScreen extends StatefulWidget {
  /// "Now" for the preview's dates; replaced in tests.
  final DateTime Function() clock;

  const PaletteSelectionScreen({super.key, this.clock = DateTime.now});

  /// The page's title.
  static String get title => L10n.current.paletteTitle;

  static const Key useKey = Key('paletteUse');

  /// `palette_lagoon`.
  static Key chipKey(ColorPalette p) => Key('palette_${p.name}');

  /// The button's words: "Use this palette" when the palette changes (with
  /// the theme or not), "Use this theme" when only the theme does, and
  /// "Done" when nothing would change.
  static String useLabel({
    required bool paletteChanged,
    required bool themeChanged,
  }) => paletteChanged
      ? L10n.current.paletteUsePalette
      : themeChanged
      ? L10n.current.paletteUseTheme
      : L10n.current.commonDone;

  @override
  State<PaletteSelectionScreen> createState() => _PaletteSelectionScreenState();
}

class _PaletteSelectionScreenState extends State<PaletteSelectionScreen> {
  late ColorPalette _palette;
  late AppThemeMode _mode;
  late final PalettePreviewWorld _world;

  /// The palette in use when the page opened: the one compared with. Kept
  /// as the page leaves after Use, so the preview stays still.
  late final ColorPalette _yours;

  /// Whether the preview's edge stands across it.
  final ValueNotifier<bool> _comparing = ValueNotifier(false);

  @override
  void initState() {
    super.initState();
    final applied = context.read<ThemeBloc>().state;
    _palette = _yours = applied.palette;
    _mode = applied.mode;
    _world = PalettePreviewWorld.at(widget.clock());
  }

  @override
  void dispose() {
    _comparing.dispose();
    super.dispose();
  }

  void _pick(ColorPalette palette) {
    if (palette == _palette) return;
    AppHaptics.selection();
    // The handle goes back to its place with every pick.
    _comparing.value = false;
    setState(() => _palette = palette);
  }

  void _use() {
    final bloc = context.read<ThemeBloc>();
    final applied = bloc.state;
    if (_mode != applied.mode) bloc.add(ThemeChanged(_mode));
    if (_palette != applied.palette) bloc.add(ColorPaletteChanged(_palette));
    Navigator.of(context).maybePop();
  }

  String _previewLabel(Brightness brightness) {
    final e = _world.entity;
    String a(double v) => LineCopy.amount(v, e.currency);
    final name = paletteOptions.firstWhere((o) => o.palette == _palette).label;
    final t = L10n.current;
    final mode = brightness == Brightness.light
        ? t.themeLightWord
        : t.themeDarkWord;
    final bill = _world.bill;
    final text = t.palettePreviewSpoken(
      name,
      mode,
      a(e.dailySafeToSpend),
      a(e.todaySpent),
      a(e.remainingToday),
      bill.title,
      a(bill.amount!),
      a(e.periodSpent),
      a(e.upcomingCommitments),
      a(e.reservedAmount ?? 0),
      a(e.remainingSavingsTarget ?? 0),
    );
    return CurrencyFormatter.forSpeech(text);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final applied = context.watch<ThemeBloc>().state;
    final platform = MediaQuery.platformBrightnessOf(context);
    final brightness = PaletteLooks.brightnessOf(_mode, platform);
    final look = PaletteLooks.theme(_palette, brightness);
    final note = PaletteLooks.closeNote(_palette, brightness);
    final surface = theme.cardTheme.color ?? theme.colorScheme.surface;
    // The preview's words are capped at 130 %, as Home caps its figure.
    final band = PalettePreviewBand.heightAt(MediaQuery.textScalerOf(context));

    return Scaffold(
      backgroundColor: surface,
      appBar: AppBar(title: Text(PaletteSelectionScreen.title)),
      body: AppPageBody(
        padding: EdgeInsets.zero,
        builder: (context, padding) {
          final sides = EdgeInsets.only(
            left: padding.left,
            right: padding.right,
          );
          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: sides,
                sliver: Theme(
                  data: look,
                  child: MediaQuery.withClampedTextScaling(
                    maxScaleFactor: 1.3,
                    child: SliverMainAxisGroup(
                      slivers: [
                        SliverPersistentHeader(
                          pinned: true,
                          delegate: _BandDelegate(
                            band,
                            comparing: _comparing,
                            tried: PaletteComparePreview.nameOf(_palette),
                            yours: PaletteComparePreview.nameOf(_yours),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: PaletteComparePreview(
                            world: _world,
                            yours: _yours,
                            tried: _palette,
                            brightness: brightness,
                            semanticsLabel: _previewLabel(brightness),
                            comparing: _comparing,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: sides,
                sliver: SliverToBoxAdapter(
                  child: _Chooser(
                    palette: _palette,
                    mode: _mode,
                    brightness: brightness,
                    platform: platform,
                    note: note,
                    surface: surface,
                    onPalette: _pick,
                    onMode: (mode) => setState(() => _mode = mode),
                  ),
                ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: _UseBar(
        label: PaletteSelectionScreen.useLabel(
          paletteChanged: _palette != applied.palette,
          themeChanged: _mode != applied.mode,
        ),
        surface: surface,
        onPressed: _use,
      ),
    );
  }
}

/// Pins "Preview, until you tap Use" at the top of the preview; while the
/// two palettes stand side by side, it names them.
class _BandDelegate extends SliverPersistentHeaderDelegate {
  final double height;
  final ValueNotifier<bool> comparing;
  final String tried;
  final String yours;

  _BandDelegate(
    this.height, {
    required this.comparing,
    required this.tried,
    required this.yours,
  });

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(BuildContext context, double shrink, bool overlaps) =>
      SizedBox.expand(
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: double.infinity,
            child: ValueListenableBuilder(
              valueListenable: comparing,
              builder: (context, comparing, _) => PalettePreviewBand(
                comparing: comparing,
                tried: tried,
                yours: yours,
              ),
            ),
          ),
        ),
      );

  @override
  bool shouldRebuild(_BandDelegate old) =>
      old.height != height || old.tried != tried || old.yours != yours;
}

/// The chooser docked under the preview, in the look the app uses now:
/// "Palette" and six chips, "Theme" and its segment, then the close-pair
/// note when the tried line needs it.
class _Chooser extends StatelessWidget {
  final ColorPalette palette;
  final AppThemeMode mode;
  final Brightness brightness;
  final Brightness platform;
  final String? note;
  final Color surface;
  final ValueChanged<ColorPalette> onPalette;
  final ValueChanged<AppThemeMode> onMode;

  const _Chooser({
    required this.palette,
    required this.mode,
    required this.brightness,
    required this.platform,
    required this.note,
    required this.surface,
    required this.onPalette,
    required this.onMode,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final muted = theme.colorScheme.onSurfaceVariant;
    final large = MediaQuery.textScalerOf(context).scale(1) >= 1.5;
    final label = LineType.meta.copyWith(
      fontWeight: FontWeight.w700,
      color: muted,
    );
    final perRow = large ? 2 : 3;
    final rows = <List<PaletteOption>>[
      for (var i = 0; i < paletteOptions.length; i += perRow)
        paletteOptions.sublist(i, (i + perRow).clamp(0, paletteOptions.length)),
    ];
    final n = note;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: surface,
        border: Border(top: BorderSide(color: line.track)),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(context.l10n.paletteHeading, style: label),
            ),
            const SizedBox(height: 6),
            for (final (r, row) in rows.indexed) ...[
              if (r > 0) const SizedBox(height: 6),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < perRow; i++) ...[
                      if (i > 0) const SizedBox(width: 6),
                      Expanded(
                        child: i < row.length
                            ? _PaletteChip(
                                key: PaletteSelectionScreen.chipKey(
                                  row[i].palette,
                                ),
                                option: row[i],
                                brightness: brightness,
                                selected: row[i].palette == palette,
                                onTap: () => onPalette(row[i].palette),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            SizedBox(height: large ? 48 : 34),
            Semantics(
              header: true,
              child: Text(context.l10n.themeHeading, style: label),
            ),
            const SizedBox(height: 6),
            ThemeSelector(selectedMode: mode, onChanged: onMode),
            if (mode == AppThemeMode.system)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  context.l10n.themeFollowsPhone(
                    platform == Brightness.light
                        ? context.l10n.themeLightWord
                        : context.l10n.themeDarkWord,
                  ),
                  style: LineType.meta.copyWith(color: muted),
                ),
              ),
            if (n != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: _CloseNote(key: const Key('paletteCloseNote'), text: n),
              ),
          ],
        ),
      ),
    );
  }
}

/// One palette: a 32 dp dot in its line colour (in the brightness being
/// tried) with a spent dot inside, and its name. The picked one is filled
/// `raised`, outlined in ink, and its dot carries a check badge, which
/// scales in (160 ms) and fades out (120 ms); at once with reduced motion.
class _PaletteChip extends StatelessWidget {
  final PaletteOption option;
  final Brightness brightness;
  final bool selected;
  final VoidCallback onTap;

  const _PaletteChip({
    super.key,
    required this.option,
    required this.brightness,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final line = context.line;
    final tried = PaletteLooks.line(option.palette, brightness);
    const radius = BorderRadius.all(Radius.circular(14));
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: context.l10n.paletteChipSpoken(option.label, option.description),
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: selected ? line.raised : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? ink : line.track,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 32,
                    height: 32,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: tried.brand,
                            shape: BoxShape.circle,
                          ),
                          child: Container(
                            width: 13,
                            height: 13,
                            decoration: BoxDecoration(
                              color: tried.spent,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        PositionedDirectional(
                          end: -6,
                          bottom: -4,
                          child: AnimatedSwitcher(
                            duration: AppMotion.respectReducedMotion(
                              context,
                              AppMotion.crossFade,
                            ),
                            reverseDuration: AppMotion.respectReducedMotion(
                              context,
                              AppMotion.micro,
                            ),
                            switchInCurve: AppMotion.lineOut,
                            switchOutCurve: AppMotion.lineIn,
                            transitionBuilder: (child, animation) =>
                                FadeTransition(
                                  opacity: animation,
                                  child: ScaleTransition(
                                    scale: Tween<double>(
                                      begin: 0.6,
                                      end: 1,
                                    ).animate(animation),
                                    child: child,
                                  ),
                                ),
                            child: selected
                                ? _Badge(ring: line.raised)
                                : const SizedBox.square(dimension: 22),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    option.label,
                    textAlign: TextAlign.center,
                    style: LineType.meta.copyWith(
                      height: 1.2,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                      color: ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The check on the picked palette's dot: an 18 dp ink circle with a
/// ground-coloured tick, ringed so it reads over the dot.
class _Badge extends StatelessWidget {
  final Color ring;

  const _Badge({required this.ring});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: theme.colorScheme.onSurface,
        shape: BoxShape.circle,
        border: Border.all(color: ring, width: 2),
      ),
      child: Icon(
        Icons.check_rounded,
        size: 12,
        color: theme.scaffoldBackgroundColor,
      ),
    );
  }
}

/// The close-pair note: an info icon and the sentence, on `raised`.
class _CloseNote extends StatelessWidget {
  final String text;

  const _CloseNote({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final dark = theme.brightness == Brightness.dark;
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: line.raised,
          borderRadius: const BorderRadius.all(Radius.circular(14)),
          border: dark ? Border.all(color: line.hair) : null,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(
                  Icons.info_outline_rounded,
                  size: 18,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  text,
                  style: LineType.meta.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The pinned bar with the page's one filled action, on a 1 dp edge.
class _UseBar extends StatelessWidget {
  final String label;
  final Color surface;
  final VoidCallback onPressed;

  const _UseBar({
    required this.label,
    required this.surface,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: surface,
        border: Border(top: BorderSide(color: context.line.track)),
      ),
      child: SafeArea(
        top: false,
        child: AppPageBody(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
          builder: (context, padding) => Padding(
            padding: padding,
            child: PrimaryButton(
              buttonKey: PaletteSelectionScreen.useKey,
              label: label,
              onPressed: onPressed,
            ),
          ),
        ),
      ),
    );
  }
}
