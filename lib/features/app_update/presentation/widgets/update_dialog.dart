import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/widgets/app_animated_size.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../core/widgets/fact_rows.dart';
import '../../domain/entities/app_update_result.dart';
import 'update_prompt_policy.dart';

/// The dialog offering a newer release.
///
/// Start-aligned, the versions as two facts, then Later (the safe first
/// choice, with the focus) and Update (the one ink button) end-aligned,
/// with Skip this version under them at the start edge. The words scroll
/// while the buttons stay pinned at the foot, and the dialog sits at the
/// foot of the screen, so a line added above the buttons grows it upwards
/// and Update stays where the thumb is.
///
/// Every way out but Skip this version counts as Later: Update, Later and
/// Back keep it away for [UpdatePromptPolicy.laterFor]. When the release
/// page can't open, the dialog says so above its buttons rather than in a
/// notice under its dim layer.
class UpdateDialog extends StatefulWidget {
  final AppUpdateResult result;

  const UpdateDialog({super.key, required this.result});

  static const String openFailed =
      "Couldn't open the release page. Tap Update to try again.";
  static const String noReleasePage = 'This update has no release page.';
  static const String invalidLink = "This update's link isn't valid.";
  static const String copyLink = 'Copy link';
  static const String linkCopied = 'Link copied';

  /// Opens the release page in the browser; replaced in tests.
  @visibleForTesting
  static Future<bool> Function(Uri uri) launch = _launch;

  static Future<bool> _launch(Uri uri) =>
      launchUrl(uri, mode: LaunchMode.externalApplication);

  /// Convenience method to show the dialog via Navigator.
  ///
  /// The [context] must be below [MaterialApp] so that [MaterialLocalizations]
  /// is available.
  static Future<void> show(BuildContext context, AppUpdateResult result) {
    return AppDialog.show<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => UpdateDialog(result: result),
    );
  }

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<UpdateDialog> {
  bool _launching = false;
  bool _skipped = false;

  /// Why Update didn't open the page; null while nothing failed.
  String? _failure;

  /// The page has a usable link the browser didn't open: it can be copied.
  bool _canCopy = false;
  bool _copied = false;
  Timer? _copiedTimer;

  @override
  void dispose() {
    _copiedTimer?.cancel();
    super.dispose();
  }

  void _fail(String words, {bool canCopy = false}) => setState(() {
    _launching = false;
    _failure = words;
    _canCopy = canCopy;
  });

  Future<void> _update() async {
    if (_launching) return;
    final url = widget.result.releaseUrl.trim();
    if (url.isEmpty) return _fail(UpdateDialog.noReleasePage);
    final uri = Uri.tryParse(url);
    if (uri == null || (!uri.isScheme('http') && !uri.isScheme('https'))) {
      return _fail(UpdateDialog.invalidLink);
    }

    setState(() => _launching = true);
    final navigator = Navigator.of(context);
    var launched = false;
    try {
      launched = await UpdateDialog.launch(uri);
    } catch (e) {
      debugPrint('[error] Opening the release page: $e');
    }
    if (!mounted) return;
    if (launched) {
      // Closing counts as Later (the PopScope below).
      navigator.pop();
    } else {
      _fail(UpdateDialog.openFailed, canCopy: true);
    }
  }

  Future<void> _copy() async {
    final direction = Directionality.of(context);
    try {
      await Clipboard.setData(
        ClipboardData(text: widget.result.releaseUrl.trim()),
      );
    } catch (e) {
      debugPrint('[error] Copying the release link: $e');
      return;
    }
    if (!mounted) return;
    setState(() => _copied = true);
    // Said on its own, politely, so the failure line isn't read again.
    unawaited(SemanticsService.announce(UpdateDialog.linkCopied, direction));
    _copiedTimer?.cancel();
    _copiedTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final body = theme.textTheme.bodyMedium?.copyWith(color: ink, height: 1.5);
    final notes = _cleanReleaseNotes(widget.result.releaseNotes);

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) return;
        unawaited(
          _skipped
              ? UpdatePromptPolicy.skip(widget.result.latestVersion)
              : UpdatePromptPolicy.later(),
        );
      },
      child: Dialog(
        alignment: Alignment.bottomCenter,
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The words scroll at large text and in landscape; the buttons
            // stay pinned under them.
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        'Update available',
                        style:
                            DialogTheme.of(context).titleTextStyle ??
                            theme.textTheme.titleLarge,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.smd),
                    Text(
                      'A newer release is on GitHub. Update opens its page in '
                      'your browser, where you can download and install it. '
                      'Nothing is installed automatically.',
                      style: body,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    FactRows(
                      rows: [
                        FactRow(
                          label: 'Current version',
                          value: 'v${widget.result.currentVersion}',
                        ),
                        FactRow(
                          label: 'Latest version',
                          value: 'v${widget.result.latestVersion}',
                        ),
                      ],
                    ),
                    if (notes.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Semantics(
                        header: true,
                        child: Text(
                          "What's new",
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: ink,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        notes,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: muted,
                          height: 1.5,
                        ),
                      ),
                    ],
                    AppAnimatedSize(
                      duration: AppMotion.standard,
                      curve: AppMotion.lineOut,
                      alignment: Alignment.topCenter,
                      child: _failure == null
                          ? const SizedBox(width: double.infinity)
                          : _FailureLine(
                              key: ValueKey(_failure),
                              words: _failure!,
                              copy: !_canCopy
                                  ? null
                                  : _CopyLinkButton(
                                      copied: _copied,
                                      onPressed: _copy,
                                    ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.smd,
                AppSpacing.lg,
                0,
              ),
              child: Wrap(
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  TextButton(
                    key: const Key('updateLater'),
                    autofocus: true,
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Later'),
                  ),
                  FilledButton(
                    key: const Key('updateOpen'),
                    style: FilledButton.styleFrom(
                      backgroundColor: ink,
                      foregroundColor: theme.scaffoldBackgroundColor,
                    ),
                    onPressed: _launching ? null : _update,
                    child: _launching
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Update'),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpacing.sm,
                0,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  key: const Key('updateSkip'),
                  onPressed: () {
                    _skipped = true;
                    Navigator.of(context).pop();
                  },
                  child: const Text('Skip this version'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Strips leading markdown and cleans up raw release notes for display.
  String _cleanReleaseNotes(String notes) {
    var cleaned = notes.trim();
    // Remove leading markdown headers
    cleaned = cleaned.replaceAll(RegExp(r'^#{1,6}\s+', multiLine: true), '');
    // Trim to a reasonable preview length
    if (cleaned.length > 500) {
      cleaned = '${cleaned.substring(0, 500)}…';
    }
    return cleaned;
  }
}

/// Why Update didn't open the page, right above the buttons: the warning
/// sign and the sentence in ink, the sentence alone a live region, and an
/// optional [copy] button under it, start-aligned with its words. Fades in
/// over 180 ms while the dialog opens room for it (at once with reduced
/// motion).
class _FailureLine extends StatelessWidget {
  final String words;
  final Widget? copy;

  const _FailureLine({super.key, required this.words, this.copy});

  static const double _icon = 18;
  static const double _gap = AppSpacing.sm;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final line = Padding(
      padding: const EdgeInsets.only(top: AppSpacing.smd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(
                  Icons.warning_amber_rounded,
                  size: _icon,
                  color: ink,
                ),
              ),
              const SizedBox(width: _gap),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    words,
                    key: const Key('updateFailure'),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: ink,
                      fontWeight: FontWeight.w600,
                      height: 1.45,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (copy != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: _icon + _gap),
              child: copy,
            ),
        ],
      ),
    );
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: AppMotion.respectReducedMotion(
        context,
        const Duration(milliseconds: 180),
      ),
      curve: AppMotion.lineOut,
      builder: (context, opacity, child) =>
          Opacity(opacity: opacity, child: child),
      child: line,
    );
  }
}

/// "Copy link", a 48 dp text button; once tapped, "Link copied" with a
/// tick for 2 s, confirmed in place.
class _CopyLinkButton extends StatelessWidget {
  final bool copied;
  final VoidCallback onPressed;

  const _CopyLinkButton({required this.copied, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return TextButton(
      key: const Key('updateCopyLink'),
      style: TextButton.styleFrom(
        padding: EdgeInsets.zero,
        minimumSize: const Size(AppSizes.touchTarget, AppSizes.touchTarget),
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
      onPressed: onPressed,
      child: copied
          ? const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_rounded, size: 18),
                SizedBox(width: 6),
                Text(
                  UpdateDialog.linkCopied,
                  style: TextStyle(decoration: TextDecoration.none),
                ),
              ],
            )
          : const Text(UpdateDialog.copyLink),
    );
  }
}
