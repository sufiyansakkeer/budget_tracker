import 'package:flutter/material.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_list.dart';
import '../../../../l10n/l10n.dart';
import '../../domain/entities/app_language.dart';

/// Settings → Language: the phone's language, or one of the app's. Each
/// language is named in itself ("العربية"), so it can be found whatever
/// the app is in now. The tick moves to the row tapped, holds for a beat
/// so the choice is seen, and the sheet drops; Settings switches the
/// language once it has.
class LanguageSheet extends StatefulWidget {
  final AppLanguage selected;

  const LanguageSheet({super.key, required this.selected});

  /// The chosen language, or null when the sheet was closed.
  static Future<AppLanguage?> show(
    BuildContext context, {
    required AppLanguage selected,
  }) => AppBottomSheet.show<AppLanguage>(
    context: context,
    builder: (_) => LanguageSheet(selected: selected),
  );

  /// How long the tick stays on the chosen row before the sheet drops.
  static const Duration hold = AppMotion.crossFade;

  @override
  State<LanguageSheet> createState() => _LanguageSheetState();
}

class _LanguageSheetState extends State<LanguageSheet> {
  late AppLanguage _selected = widget.selected;
  bool _closing = false;

  Future<void> _choose(AppLanguage language) async {
    if (_closing) return;
    AppHaptics.selection();
    setState(() {
      _selected = language;
      _closing = true;
    });
    final reduced = AppMotion.isReduced(context);
    if (!reduced) await Future<void>.delayed(LanguageSheet.hold);
    if (mounted) Navigator.of(context).pop(language);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final reduced = AppMotion.isReduced(context);
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSheetHeader(
            title: l10n.settingsLanguage,
            subtitle: l10n.settingsLanguageSheetSub,
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpacing.lg,
              0,
              AppSpacing.md,
              AppSpacing.md,
            ),
            child: AppGroupedList(
              children: [
                for (final language in AppLanguage.values)
                  _row(context, language, l10n, scheme, reduced),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(
    BuildContext context,
    AppLanguage language,
    AppLocalizations l10n,
    ColorScheme scheme,
    bool reduced,
  ) {
    final name = language.nativeName ?? l10n.settingsLanguageSystem;
    final chosen = language == _selected;
    return AppListRow(
      key: Key('languageOption_${language.name}'),
      title: name,
      subtitle: language == AppLanguage.system
          ? l10n.settingsLanguageSystemSub
          : null,
      semanticLabel: chosen ? l10n.settingsLanguageChosen(name) : name,
      // The tick pops in where it lands and fades where it leaves.
      trailing: AnimatedSwitcher(
        duration: reduced ? Duration.zero : AppMotion.fast,
        switchInCurve: AppMotion.enter,
        switchOutCurve: AppMotion.exit,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.6, end: 1).animate(animation),
            child: child,
          ),
        ),
        child: chosen
            ? Icon(
                Icons.check_rounded,
                key: const ValueKey('chosen'),
                color: scheme.primary,
              )
            : const SizedBox(key: ValueKey('not'), width: 24, height: 24),
      ),
      onTap: () => _choose(language),
    );
  }
}
