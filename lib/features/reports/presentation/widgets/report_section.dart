import 'package:flutter/material.dart';

import '../../../../core/theme/app_typography.dart';

/// A section of the C4 Reports screen (spec §3.4, `c-sec`): an h2 at
/// 20 / 700 (tracking −0.015 em), an optional muted description at 14 dp
/// capped at 34 em, then its content 12 dp below. Every Reports section
/// uses it, the kept ones too (decision D5), so they read as one page.
///
/// For screen readers the section is a node of its own, its title a
/// header read with the description.
class ReportSection extends StatelessWidget {
  final String title;
  final String? subtitle;

  /// Beside the title (an info icon).
  final Widget? trailing;
  final Widget child;

  const ReportSection({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    required this.child,
  });

  /// The h2: 20 / 700, tracking −0.015 em.
  static TextStyle titleStyle(BuildContext context) => TextStyle(
    fontFamily: AppTypography.fontFamily,
    fontFamilyFallback: AppTypography.fontFamilyFallback,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -0.3,
    color: Theme.of(context).colorScheme.onSurface,
  );

  /// The description: 14 dp in `muted`.
  static TextStyle subtitleStyle(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return TextStyle(
      fontFamily: AppTypography.fontFamily,
      fontFamilyFallback: AppTypography.fontFamilyFallback,
      fontSize: 14,
      fontWeight: FontWeight.w400,
      height: dark ? 1.5 : 1.45,
      letterSpacing: dark ? 0.17 : 0,
      color: theme.colorScheme.onSurfaceVariant,
    );
  }

  /// Descriptions stop at 34 em (about 65 characters) of 14 dp.
  static const double measure = 34 * 14;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: MergeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(title, style: titleStyle(context)),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 4),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: measure),
                          child: Text(subtitle!, style: subtitleStyle(context)),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
