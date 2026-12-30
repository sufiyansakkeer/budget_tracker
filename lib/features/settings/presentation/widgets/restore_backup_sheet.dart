import 'package:flutter/material.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/files/file_delivery_service.dart';
import '../../../../core/theme/app_tone.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_fade_swap.dart';
import '../../../../core/widgets/app_notice.dart';
import '../../../../core/widgets/change_motion.dart';
import '../../../../core/widgets/line_outline_button.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../dashboard/presentation/line/coming_up.dart' show RollingText;
import '../../domain/entities/settings_failure.dart';
import '../../domain/services/backup_service.dart';
import '../../domain/usecases/restore_data_usecase.dart';
import '../../../../l10n/l10n.dart';
import 'data_words.dart';

/// Backs this phone up before a restore: null when the person closed the
/// destination question, else what the backup did.
typedef RestoreBackUp =
    Future<SettingsResult<FileDeliveryOutcome>?> Function(BuildContext context);

/// Runs the confirmed restore, telling [onStage] each stage as it starts.
typedef RestoreRun =
    Future<SettingsResult<RestoredData>> Function(
      void Function(RestoreStage stage) onStage,
    );

/// How the restore sheet closed.
enum RestoreSheetOutcome {
  /// Closed or cancelled; nothing was written.
  cancelled,

  /// Restore was chosen, for the caller to run ([RestoreBackupSheet.show]).
  confirmed,

  /// The sheet ran the restore and was closed after it.
  restored,

  /// The restore ended and the person chose Open Today.
  openToday,

  /// The restore failed and the person chose to pick the file again.
  chooseAgain,
}

/// "Restore this backup?": what this phone holds beside what the backup
/// holds, what a restore would lose, and the safe step first.
///
/// When the phone has records the backup lacks and hasn't been backed up
/// since, a caution names them and "Back up this phone first" is the one
/// filled action, with "Restore without a backup" under it. Once that backup
/// reaches somewhere, the sheet says so and Restore becomes the ink button
/// beside Cancel, which takes the focus. With nothing to lose, Restore is
/// the ink button from the start.
///
/// Given [restore] ([run]), the restore runs in this sheet and ends here:
/// Restore answers on the tap ("Restoring…"; Close and Cancel go), the
/// steps show past 300 ms and tick as each really ends, and the phone's
/// counts turn muted under "Replacing…" while the data is written. Once
/// written, the phone column, counted again, rolls to its new figures row
/// by row, each with a check where it matches the backup, and the sheet
/// offers Close and Open Today. A failure says once that nothing changed.
/// The sheet keeps one height throughout, so its top never moves.
class RestoreBackupSheet extends StatefulWidget {
  final RestorePreview preview;

  /// Runs Back up; null where there is nothing to back up from.
  final RestoreBackUp? backUp;

  /// When a backup of this phone last reached the person.
  final DateTime? lastBackupAt;

  /// Today, for "Today" in the table; tests pin it.
  final DateTime Function() clock;

  /// Runs the restore in the sheet; null to pop
  /// [RestoreSheetOutcome.confirmed] for the caller to run it.
  final RestoreRun? restore;

  /// True while the restore runs, when the sheet can't be closed.
  final ValueNotifier<bool>? working;

  const RestoreBackupSheet({
    super.key,
    required this.preview,
    this.backUp,
    this.lastBackupAt,
    this.clock = DateTime.now,
    this.restore,
    this.working,
  });

  static AppLocalizations get _t => L10n.current;

  static String get title => _t.restoreTitle;
  static String get backUpFirst => _t.restoreBackUpFirst;
  static String get withoutBackup => _t.restoreWithoutBackup;
  static String get replaces => _t.restoreReplaces;
  static String get notSaved => _t.restoreNotSaved;

  static String get restoring => _t.restoreRestoring;
  static String get replacingHead => _t.restoreReplacingHead;
  static String get keepOpen => _t.restoreKeepOpen;
  static String get restoredTitle => _t.restoreRestoredTitle;
  static String get failedTitle => _t.restoreFailedTitle;
  static String get appLockKept => _t.restoreAppLockKept;
  static String get nothingChanged => _t.restoreNothingChanged;
  static String get openToday => _t.restoreOpenToday;
  static String get chooseAgain => _t.restoreChooseAgain;

  /// The restore's steps, one per [RestoreStage].
  static List<String> get stages => [
    _t.restoreStageReading,
    _t.restoreStageReplacing,
    _t.restoreStageFigures,
  ];

  /// A restore that ends sooner never shows its steps.
  static const Duration revealAfter = Duration(milliseconds: 300);

  /// The ending's beats, in ms from the moment the data is written: the
  /// last tick is seen (dwell), the steps fade, the title, line and
  /// heading cross-fade with the first row, the rows turn [rowStep] apart
  /// with each check [checkAfter] later, then the actions rise.
  static const int dwellMs = 200;
  static const int turnMs = 320;
  static const int rowStep = 40;
  static const int checkAfter = 160;
  static const int actionsMs = 720;

  /// The ending, beat to beat.
  static const Duration ending = Duration(milliseconds: actionsMs);

  /// Asks before a restore, for the caller to run: true for Restore.
  static Future<bool> show(
    BuildContext context, {
    required RestorePreview preview,
    RestoreBackUp? backUp,
    DateTime? lastBackupAt,
    DateTime Function() clock = DateTime.now,
  }) async =>
      await AppBottomSheet.show<RestoreSheetOutcome>(
        context: context,
        builder: (_) => RestoreBackupSheet(
          preview: preview,
          backUp: backUp,
          lastBackupAt: lastBackupAt,
          clock: clock,
        ),
      ) ==
      RestoreSheetOutcome.confirmed;

  /// Asks before a restore and runs it in the sheet with [restore]. The
  /// sheet can't be closed while the restore runs.
  static Future<RestoreSheetOutcome> run(
    BuildContext context, {
    required RestorePreview preview,
    required RestoreRun restore,
    RestoreBackUp? backUp,
    DateTime? lastBackupAt,
    DateTime Function() clock = DateTime.now,
  }) async {
    final working = ValueNotifier(false);
    var restored = false;
    final outcome = await AppBottomSheet.show<RestoreSheetOutcome>(
      context: context,
      confirmClose: () async => !working.value,
      builder: (_) => RestoreBackupSheet(
        preview: preview,
        backUp: backUp,
        lastBackupAt: lastBackupAt,
        clock: clock,
        working: working,
        restore: (onStage) async {
          final result = await restore(onStage);
          if (result is SettingsSuccess<RestoredData>) restored = true;
          return result;
        },
      ),
    );
    return outcome ??
        (restored
            ? RestoreSheetOutcome.restored
            : RestoreSheetOutcome.cancelled);
  }

  /// Whether the phone holds records the backup lacks, with no backup of
  /// the phone made since its newest expense was written.
  static bool cautions(RestorePreview preview, DateTime? lastBackupAt) {
    if (!preview.losesAnything) return false;
    final lastWrite = preview.phoneLastWrite;
    return lastBackupAt == null ||
        lastWrite == null ||
        lastBackupAt.isBefore(lastWrite);
  }

  /// "181 expenses, 1 bill, 2 Pay later tabs and 3 budgets."
  static String lostWords(RestorePreview p) => _t.restoreLostList(
    DataWords.and([
      if (p.lostExpenses > 0) DataWords.expenses(p.lostExpenses),
      if (p.lostBills > 0) DataWords.bills(p.lostBills),
      if (p.lostPayLaterTabs > 0) DataWords.payLaterTabs(p.lostPayLaterTabs),
      if (p.lostLoans > 0) DataWords.loans(p.lostLoans),
      if (p.lostBudgets > 0) DataWords.budgets(p.lostBudgets),
    ]),
  );

  /// "3 budgets, 168 expenses, 4 bills and 2 Pay later tabs".
  static String holdsWords(BackupSummary s) => DataWords.and([
    DataWords.budgets(s.budgets),
    DataWords.expenses(s.expenses),
    DataWords.bills(s.bills),
    DataWords.payLaterTabs(s.payLaterTabs),
    if (s.loans > 0) DataWords.loans(s.loans),
  ]);

  /// Why a restore that passed the preview failed, by the stage it failed
  /// in: a file that can't be read, or data this phone couldn't write.
  static String failedWords(SettingsFailure failure, RestoreStage? stage) =>
      switch (failure.type) {
        SettingsErrorType.unsupportedSchema => failure.message,
        SettingsErrorType.wrongFileKind => _withoutNothingChanged(
          failure.message,
        ),
        _ when stage == RestoreStage.replacing => _t.restoreCouldntWrite,
        _ => _t.restoreCouldntRead,
      };

  static String _withoutNothingChanged(String message) {
    final tail = _t.restoreNothingWasChanged;
    final trimmed = message.trim();
    return trimmed.endsWith(tail)
        ? trimmed.substring(0, trimmed.length - tail.length).trim()
        : trimmed;
  }

  @override
  State<RestoreBackupSheet> createState() => _RestoreBackupSheetState();
}

/// Where the sheet is in a restore it runs.
enum _Phase {
  /// Asking (Restore, Cancel, maybe Back up first).
  choosing,

  /// Restore tapped; the steps aren't shown yet.
  locked,

  /// Past [RestoreBackupSheet.revealAfter]: the steps show.
  working,

  /// Written: the ending plays.
  ended,

  /// Nothing was written.
  failed,
}

/// A step's mark.
enum _Step { waiting, running, done, failed }

class _RestoreBackupSheetState extends State<RestoreBackupSheet>
    with TickerProviderStateMixin {
  final _caution = GlobalKey();
  final _cancel = FocusNode();
  final _scroll = ScrollController();
  late final bool _cautions = RestoreBackupSheet.cautions(
    widget.preview,
    widget.lastBackupAt,
  );

  /// Waits [RestoreBackupSheet.revealAfter] before the steps show. Timing,
  /// not motion: it keeps its length with reduced motion.
  late final AnimationController _reveal;

  /// The ending's clock; its beats change the sheet (see [_onBeat]).
  late final AnimationController _clock;

  bool _backingUp = false;

  /// The line under the caution after a backup that didn't reach anywhere.
  String? _status;

  /// What the backup did, once it reached somewhere.
  FileDeliveryOutcome? _backedUp;

  _Phase _phase = _Phase.choosing;
  final List<_Step> _steps = List.filled(
    RestoreStage.values.length,
    _Step.waiting,
  );

  /// The stage running, or the last one that ran.
  RestoreStage? _stage;

  /// Whether the steps were shown.
  bool _revealed = false;

  /// What the restore left; set when it ends.
  RestoredData? _restored;

  /// Why it failed; set when it fails.
  String? _failure;

  /// The ending's last beat reached, in ms; -1 before it starts.
  int _beat = -1;

  /// The ending was settled at once by a tap: what moves jumps to its end.
  bool _settled = false;

  /// Reduced motion when the ending started: every beat lands with the
  /// dwell.
  bool _reducedEnd = false;

  bool _confirmed = false;

  bool get _runs => widget.restore != null;

  @override
  void initState() {
    super.initState();
    _reveal = AnimationController(
      vsync: this,
      duration: RestoreBackupSheet.revealAfter,
      animationBehavior: AnimationBehavior.preserve,
    )..addStatusListener(_onReveal);
    _clock = AnimationController(
      vsync: this,
      duration: RestoreBackupSheet.ending,
      animationBehavior: AnimationBehavior.preserve,
    )..addListener(_onBeat);
  }

  @override
  void dispose() {
    _reveal.dispose();
    _clock.dispose();
    _scroll.dispose();
    _cancel.dispose();
    super.dispose();
  }

  Future<void> _backUp() async {
    final backUp = widget.backUp;
    if (backUp == null || _backingUp) return;
    setState(() => _backingUp = true);
    final result = await backUp(context);
    if (!mounted) return;
    setState(() {
      _backingUp = false;
      switch (result) {
        case null:
          break;
        case SettingsSuccess(data: FileDeliveryOutcome.cancelled):
          _status = RestoreBackupSheet.notSaved;
        case SettingsSuccess(:final data):
          _status = null;
          _backedUp = data;
        case SettingsError():
          _status = L10n.current.restoreBackupFailed;
      }
    });
    if (_backedUp != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _cancel.requestFocus();
      });
    } else if (_status != null) {
      // The answer is in the caution: bring it into view.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final target = _caution.currentContext;
        if (target == null || !mounted) return;
        Scrollable.ensureVisible(
          target,
          duration: AppMotion.respectReducedMotion(context, AppMotion.move),
          curve: AppMotion.lineOut,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        );
      });
    }
  }

  // ── The restore, run here ──────────────────────────────────────────────

  /// Whether the restore is writing: nothing may close the sheet.
  bool get _busy => _phase == _Phase.locked || _phase == _Phase.working;

  /// Closes the sheet with [outcome], never while the restore writes (a
  /// key press on a button that has just left can't reach here either).
  void _close(RestoreSheetOutcome outcome) {
    if (_busy || !mounted) return;
    Navigator.of(context).pop(outcome);
  }

  void _cancelled() => _close(RestoreSheetOutcome.cancelled);

  Future<void> _restore() async {
    final restore = widget.restore;
    if (restore == null) {
      Navigator.of(context).pop(RestoreSheetOutcome.confirmed);
      return;
    }
    if (_phase != _Phase.choosing) return;
    AppHaptics.selection();
    widget.working?.value = true;
    setState(() => _phase = _Phase.locked);
    _reveal.forward(from: 0);
    final result = await restore(_onStage);
    if (!mounted) return;
    _reveal.stop();
    widget.working?.value = false;
    switch (result) {
      case SettingsSuccess(:final data):
        _end(data);
      case SettingsError(:final failure):
        _fail(failure);
    }
  }

  void _onStage(RestoreStage stage) {
    if (!mounted) return;
    setState(() {
      for (var i = 0; i < stage.index; i++) {
        _steps[i] = _Step.done;
      }
      _steps[stage.index] = _Step.running;
      _stage = stage;
    });
  }

  void _onReveal(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted) return;
    if (_phase != _Phase.locked) return;
    setState(() {
      _phase = _Phase.working;
      _revealed = true;
    });
  }

  void _end(RestoredData data) {
    _reducedEnd = AppMotion.isReduced(context);
    setState(() {
      _phase = _Phase.ended;
      _restored = data;
      _steps.fillRange(0, _steps.length, _Step.done);
    });
    // Without steps on screen there is no last tick to dwell on.
    _clock.forward(
      from: _revealed
          ? 0
          : RestoreBackupSheet.dwellMs / RestoreBackupSheet.actionsMs,
    );
  }

  void _fail(SettingsFailure failure) {
    AppHaptics.reject();
    setState(() {
      _phase = _Phase.failed;
      final stage = _stage;
      if (stage != null) _steps[stage.index] = _Step.failed;
      _failure = RestoreBackupSheet.failedWords(failure, stage);
    });
    _toTop();
  }

  /// The ending's clock reached a new beat.
  void _onBeat() {
    var ms = (_clock.value * RestoreBackupSheet.actionsMs).round();
    // Reduced motion: the dwell stays, then everything lands at once.
    if (_reducedEnd && ms >= RestoreBackupSheet.dwellMs) {
      ms = RestoreBackupSheet.actionsMs;
    }
    // Only a crossed beat changes the sheet: between beats nothing builds.
    ms = _beats.lastWhere((b) => b <= ms, orElse: () => -1);
    if (ms == _beat) return;
    final before = _beat;
    setState(() => _beat = ms);
    if (!_confirmed && ms >= RestoreBackupSheet.dwellMs) {
      _confirmed = true;
      AppHaptics.confirm();
    }
    if (before < RestoreBackupSheet.turnMs && ms >= RestoreBackupSheet.turnMs) {
      _toTop();
    }
  }

  /// The table has a Loans row only where one side has some.
  bool get _showsLoans =>
      widget.preview.phone.loans > 0 || widget.preview.backup.loans > 0;

  /// Every moment the ending changes something, in ms: the dwell's end,
  /// each row turning, each check, and the actions.
  late final List<int> _beats = {
    RestoreBackupSheet.dwellMs,
    for (var i = 0; i < (_showsLoans ? 6 : 5); i++) ...[
      RestoreBackupSheet.turnMs + i * RestoreBackupSheet.rowStep,
      RestoreBackupSheet.turnMs +
          i * RestoreBackupSheet.rowStep +
          RestoreBackupSheet.checkAfter,
    ],
    RestoreBackupSheet.actionsMs,
  }.toList()..sort();

  bool _past(int ms) => _phase == _Phase.ended && _beat >= ms;

  /// A tap during the ending ends it at once.
  void _settle() {
    if (_phase != _Phase.ended || !_clock.isAnimating) return;
    setState(() => _settled = true);
    _clock.value = 1;
  }

  /// The ending's title is in view at any text size.
  void _toTop() {
    if (!_scroll.hasClients || _scroll.offset <= 0) return;
    if (AppMotion.isReduced(context) || _settled) {
      _scroll.jumpTo(0);
    } else {
      _scroll.animateTo(0, duration: AppMotion.move, curve: AppMotion.lineOut);
    }
  }

  // ── Building ───────────────────────────────────────────────────────────

  String _newest(DateTime? date) {
    if (date == null) return L10n.current.restoreNone;
    final today = widget.clock();
    if (date.year == today.year &&
        date.month == today.month &&
        date.day == today.day) {
      return L10n.current.commonToday;
    }
    return AppDates.weekday(date, now: today);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final p = widget.preview;
    final createdAt = p.backup.createdAt;
    final asking = _cautions && widget.backUp != null && _backedUp == null;
    final l10n = context.l10n;
    final from = createdAt == null
        ? null
        : l10n.restoreDateTime(
            AppDates.fullDay(createdAt),
            AppDates.time(context, createdAt),
          );

    final choice = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 34 * 14),
          child: Text(
            RestoreBackupSheet.replaces,
            style: LineType.body.copyWith(color: ink),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AppFadeSwap(
          child: asking
              ? _asking(context, createdAt)
              : _ready(context, createdAt),
        ),
      ],
    );

    if (!_runs) {
      return SingleChildScrollView(
        key: const Key('restoreSheet'),
        padding: const EdgeInsets.only(bottom: AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppSheetHeader(
              title: RestoreBackupSheet.title,
              // With nothing to lose, Cancel takes the focus instead.
              autofocusClose: asking,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (from != null) ...[
                    Text(
                      l10n.restoreFrom(from),
                      style: LineType.body.copyWith(color: muted),
                    ),
                    const SizedBox(height: AppSpacing.smd),
                  ],
                  _CompareTable(rows: _rows(), ticks: false),
                  const SizedBox(height: AppSpacing.smd),
                  choice,
                ],
              ),
            ),
          ],
        ),
      );
    }

    final ended = _phase == _Phase.ended;
    final turned = _past(RestoreBackupSheet.turnMs);
    final counted = _restored?.phone;
    final matches = counted != null && _matches(counted);
    final title = switch (_phase) {
      _Phase.failed => RestoreBackupSheet.failedTitle,
      _ when turned => RestoreBackupSheet.restoredTitle,
      _ => RestoreBackupSheet.title,
    };
    final holds = ended && counted != null && !matches;
    final endLine = from == null
        ? (holds ? l10n.restoreNowHolds : l10n.restoreNowMatches)
        : (holds
              ? l10n.restoreNowHoldsFrom(from)
              : l10n.restoreNowMatchesFrom(from));
    final slot = switch (_phase) {
      _Phase.choosing || _Phase.locked => 0,
      _Phase.working => 1,
      _Phase.failed => 3,
      _Phase.ended when !_past(RestoreBackupSheet.dwellMs) => _revealed ? 1 : 0,
      _Phase.ended when _past(RestoreBackupSheet.actionsMs) => 2,
      _Phase.ended => -1,
    };

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _settle(),
      child: SingleChildScrollView(
        key: const Key('restoreSheet'),
        controller: _scroll,
        padding: const EdgeInsets.only(bottom: AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _header(
              context,
              title,
              closeOn: _phase == _Phase.choosing,
              autofocusClose: asking,
              announce: _phase == _Phase.failed || turned,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Both lines are laid out from the first frame, so the
                  // longer one never moves the sheet's top.
                  _Held(
                    current: turned ? 1 : 0,
                    instant: _settled,
                    children: [
                      Text(
                        from == null ? '' : l10n.restoreFrom(from),
                        style: LineType.body.copyWith(color: muted),
                      ),
                      Text(
                        endLine,
                        key: const Key('restoreEndLine'),
                        style: LineType.body.copyWith(color: muted),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.smd),
                  _CompareTable(
                    rows: _rows(),
                    ticks: true,
                    phoneHead: _phoneHead(turned, counted),
                    settled: _settled,
                  ),
                  const SizedBox(height: AppSpacing.smd),
                  // One slot for what the sheet asks, the steps, the ending
                  // and a failure: it holds the tallest from the first frame.
                  _Held(
                    current: slot,
                    instant: _settled,
                    rise: const {2, 3},
                    fadeIn: const {
                      1: AppMotion.move,
                      2: AppMotion.move,
                      3: AppMotion.move,
                    },
                    children: [
                      choice,
                      _StepsView(steps: _steps),
                      _ending(context),
                      if (_phase == _Phase.failed) _failed(context),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _matches(BackupSummary now) {
    final b = widget.preview.backup;
    return now.budgets == b.budgets &&
        now.expenses == b.expenses &&
        now.bills == b.bills &&
        now.payLaterTabs == b.payLaterTabs &&
        now.loans == b.loans &&
        _newest(now.newestExpense) == _newest(b.newestExpense);
  }

  String _phoneHead(bool turned, BackupSummary? counted) {
    final l10n = context.l10n;
    if (turned) {
      return counted == null ? l10n.restoreHeadBefore : l10n.restoreHeadPhone;
    }
    final writing =
        (_phase == _Phase.working ||
            _phase == _Phase.locked ||
            _phase == _Phase.ended) &&
        _stage != null &&
        _stage!.index >= RestoreStage.replacing.index;
    return writing ? RestoreBackupSheet.replacingHead : l10n.restoreHeadPhone;
  }

  List<_Row> _rows() {
    final p = widget.preview;
    final l10n = context.l10n;
    final now = _restored?.phone;
    final settledAll = _past(RestoreBackupSheet.turnMs);
    final writing =
        _phase != _Phase.failed &&
        _stage != null &&
        _stage!.index >= RestoreStage.replacing.index;
    _Row row(
      int i,
      String label,
      String before,
      String backup,
      String? after, {
      bool isDate = false,
    }) {
      final turned =
          after != null &&
          _past(RestoreBackupSheet.turnMs + i * RestoreBackupSheet.rowStep);
      return _Row(
        label: label,
        before: before,
        backup: backup,
        shown: turned ? after : before,
        turned: turned,
        checked:
            turned &&
            after == backup &&
            _past(
              RestoreBackupSheet.turnMs +
                  i * RestoreBackupSheet.rowStep +
                  RestoreBackupSheet.checkAfter,
            ),
        // Muted while it's replaced; uncounted rows settle back with the
        // rest.
        muted: writing && !turned && !(now == null && settledAll),
        isDate: isDate,
      );
    }

    final loans = _showsLoans;
    return [
      row(
        0,
        l10n.settingsKindBudgets,
        '${p.phone.budgets}',
        '${p.backup.budgets}',
        now == null ? null : '${now.budgets}',
      ),
      row(
        1,
        l10n.settingsKindExpenses,
        '${p.phone.expenses}',
        '${p.backup.expenses}',
        now == null ? null : '${now.expenses}',
      ),
      row(
        2,
        l10n.commonBills,
        '${p.phone.bills}',
        '${p.backup.bills}',
        now == null ? null : '${now.bills}',
      ),
      row(
        3,
        l10n.settingsKindPayLaterTabs,
        '${p.phone.payLaterTabs}',
        '${p.backup.payLaterTabs}',
        now == null ? null : '${now.payLaterTabs}',
      ),
      if (loans)
        row(
          4,
          l10n.settingsKindLoans,
          '${p.phone.loans}',
          '${p.backup.loans}',
          now == null ? null : '${now.loans}',
        ),
      row(
        loans ? 5 : 4,
        l10n.restoreNewestExpense,
        _newest(p.phone.newestExpense),
        _newest(p.backup.newestExpense),
        now == null ? null : _newest(now.newestExpense),
        isDate: true,
      ),
    ];
  }

  /// The sheet's header: its title cross-fades between states, and Close
  /// leaves once Restore is tapped, keeping its space.
  Widget _header(
    BuildContext context,
    String title, {
    required bool closeOn,
    required bool autofocusClose,
    required bool announce,
  }) {
    final ink = Theme.of(context).colorScheme.onSurface;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.lg,
        0,
        AppSpacing.sm,
        AppSpacing.smd,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                liveRegion: announce,
                child: FadeSwap(
                  key: ValueKey(('title', _settled)),
                  swapKey: title,
                  child: Text(
                    title,
                    key: const Key('restoreTitle'),
                    style: LineType.sheetTitle.copyWith(color: ink),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            _Layer(
              on: closeOn,
              child: IconButton(
                key: const Key('sheetClose'),
                autofocus: autofocusClose,
                tooltip: context.l10n.commonClose,
                constraints: const BoxConstraints(
                  minWidth: AppSizes.touchTarget,
                  minHeight: AppSizes.touchTarget,
                ),
                icon: const Icon(Icons.close_rounded, size: 22),
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The ink button the person confirms with; it answers on the tap.
  Widget _inkButton(
    BuildContext context, {
    required Key key,
    required Widget child,
    required VoidCallback? onPressed,
  }) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final ground = theme.scaffoldBackgroundColor;
    return Pressable(
      enabled: onPressed != null,
      pressedScale: AppMotion.buttonPressedScale,
      child: FilledButton(
        key: key,
        style: FilledButton.styleFrom(
          backgroundColor: ink,
          foregroundColor: ground,
          // Locked while it restores, in the same ink: not greyed out.
          disabledBackgroundColor: ink,
          disabledForegroundColor: ground,
          minimumSize: const Size(AppSizes.touchTarget, AppSizes.touchTarget),
        ),
        onPressed: onPressed,
        child: child,
      ),
    );
  }

  /// The caution and Back up first.
  Widget _asking(BuildContext context, DateTime? createdAt) {
    final status = _status;
    final locked = _phase != _Phase.choosing;
    return Column(
      key: const ValueKey('asking'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _cautionNotice(context, createdAt, status: status),
        const SizedBox(height: AppSpacing.md),
        _Layer(
          on: !locked,
          child: PrimaryButton(
            buttonKey: const Key('restoreBackUpFirst'),
            label: RestoreBackupSheet.backUpFirst,
            isLoading: _backingUp,
            onPressed: _backUp,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          width: double.infinity,
          child: LineOutlineButton(
            key: const Key('restoreWithoutBackup'),
            label: locked
                ? RestoreBackupSheet.restoring
                : RestoreBackupSheet.withoutBackup,
            onPressed: _backingUp || locked ? null : _restore,
          ),
        ),
      ],
    );
  }

  Widget _cautionNotice(
    BuildContext context,
    DateTime? createdAt, {
    String? status,
  }) {
    final theme = Theme.of(context);
    return KeyedSubtree(
      key: _caution,
      child: AppNotice(
        key: const Key('restoreCaution'),
        tone: AppTone.caution,
        icon: Icons.warning_amber_rounded,
        title: createdAt == null
            ? context.l10n.restoreOnlyHereLost
            : context.l10n.restoreAddedAfterLost(
                AppDates.weekday(createdAt, now: widget.clock()),
              ),
        message: RestoreBackupSheet.lostWords(widget.preview),
        action: status == null
            ? null
            : Semantics(
                liveRegion: true,
                child: Padding(
                  padding: const EdgeInsets.only(
                    top: AppSpacing.xs,
                    bottom: AppSpacing.sm,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 18,
                        color: theme.colorScheme.onSurface,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          status,
                          key: const Key('restoreBackupStatus'),
                          style: LineType.body.copyWith(
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  /// Cancel and the ink Restore, after a backup or with nothing to lose.
  Widget _ready(BuildContext context, DateTime? createdAt) {
    final done = _backedUp;
    final locked = _phase != _Phase.choosing;
    return Column(
      key: const ValueKey('ready'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (done != null) ...[
          Semantics(
            liveRegion: true,
            child: AppNotice(
              key: const Key('restoreBackedUp'),
              tone: AppTone.positive,
              icon: Icons.check_circle_outline_rounded,
              title: switch (done) {
                FileDeliveryOutcome.saved => context.l10n.restoreBackupSaved,
                FileDeliveryOutcome.handedOff =>
                  context.l10n.restoreBackupHandedOff,
                _ => context.l10n.restoreBackupShared,
              },
              message: switch (done) {
                FileDeliveryOutcome.saved =>
                  context.l10n.restoreBackupSavedMessage,
                FileDeliveryOutcome.handedOff =>
                  context.l10n.restoreBackupHandedOffMessage,
                _ => context.l10n.restoreBackupSharedMessage,
              },
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ] else if (_cautions) ...[
          _cautionNotice(context, createdAt),
          const SizedBox(height: AppSpacing.md),
        ],
        Wrap(
          alignment: WrapAlignment.end,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: [
            _Layer(
              on: !locked,
              child: TextButton(
                key: const Key('restoreCancel'),
                focusNode: _cancel,
                autofocus: true,
                onPressed: _cancelled,
                child: Text(context.l10n.commonCancel),
              ),
            ),
            _inkButton(
              context,
              key: const Key('restoreConfirm'),
              onPressed: locked ? null : _restore,
              // Both labels are laid out, so the button keeps its width.
              child: _Held(
                current: locked ? 1 : 0,
                alignment: Alignment.center,
                children: [
                  Text(context.l10n.restoreRestore),
                  Text(RestoreBackupSheet.restoring),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// What a finished restore offers.
  Widget _ending(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          RestoreBackupSheet.appLockKept,
          style: LineType.body.copyWith(color: ink),
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: [
            TextButton(
              key: const Key('restoreDone'),
              onPressed: () => _close(RestoreSheetOutcome.restored),
              child: Text(context.l10n.commonClose),
            ),
            _inkButton(
              context,
              key: const Key('restoreOpenToday'),
              onPressed: () => _close(RestoreSheetOutcome.openToday),
              child: Text(RestoreBackupSheet.openToday),
            ),
          ],
        ),
      ],
    );
  }

  /// A restore that failed: nothing was written, said once.
  Widget _failed(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface;
    final body = LineType.body.copyWith(color: ink);
    return Column(
      key: const Key('restoreFailed'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(_failure ?? '', style: body),
        const SizedBox(height: AppSpacing.sm),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: RestoreBackupSheet.nothingChanged,
                style: body.copyWith(fontWeight: FontWeight.w600),
              ),
              TextSpan(
                text:
                    ' ${context.l10n.restoreStillHas(RestoreBackupSheet.holdsWords(widget.preview.phone))}',
              ),
            ],
          ),
          style: body,
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          alignment: WrapAlignment.end,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: [
            TextButton(
              key: const Key('restoreFailedClose'),
              onPressed: _cancelled,
              child: Text(context.l10n.commonClose),
            ),
            LineOutlineButton(
              key: const Key('restoreChooseAgain'),
              label: RestoreBackupSheet.chooseAgain,
              onPressed: () => _close(RestoreSheetOutcome.chooseAgain),
            ),
          ],
        ),
      ],
    );
  }
}

/// Lays out every child from the first frame, so the tallest (and widest)
/// sets the size and nothing moves when [current] changes; only [current]
/// shows, takes taps and is read. A change cross-fades: the leaving child
/// fades over 120 ms on [AppMotion.lineIn], the arriving over 160 ms (or
/// [fadeIn]) on [AppMotion.lineOut], rising 8 px where its index is in
/// [rise]. [instant] (a tap that settles the sequence) and reduced motion
/// jump.
class _Held extends StatelessWidget {
  final int current;
  final List<Widget> children;
  final bool instant;
  final Set<int> rise;
  final Map<int, Duration> fadeIn;
  final AlignmentGeometry alignment;

  const _Held({
    required this.current,
    required this.children,
    this.instant = false,
    this.rise = const {},
    this.fadeIn = const {},
    this.alignment = AlignmentDirectional.topStart,
  });

  @override
  Widget build(BuildContext context) => Stack(
    alignment: alignment,
    fit: StackFit.passthrough,
    children: [
      for (final (i, child) in children.indexed)
        _Layer(
          on: i == current,
          instant: instant,
          rise: rise.contains(i) ? 8 : 0,
          fadeIn: fadeIn[i] ?? AppMotion.crossFade,
          child: child,
        ),
    ],
  );
}

/// [child] shown or hidden with opacity (and a rise), keeping its space:
/// hidden, it takes no taps and isn't read. See [_Held].
class _Layer extends StatefulWidget {
  final bool on;
  final bool instant;
  final double rise;
  final Duration fadeIn;
  final Widget child;

  const _Layer({
    required this.on,
    required this.child,
    this.instant = false,
    this.rise = 0,
    this.fadeIn = AppMotion.crossFade,
  });

  @override
  State<_Layer> createState() => _LayerState();
}

class _LayerState extends State<_Layer> with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, value: widget.on ? 1 : 0);
  }

  @override
  void didUpdateWidget(_Layer old) {
    super.didUpdateWidget(old);
    final target = widget.on ? 1.0 : 0.0;
    if (widget.instant || AppMotion.isReduced(context)) {
      if (_c.value != target || _c.isAnimating) _c.value = target;
      return;
    }
    if (old.on == widget.on) return;
    if (widget.on) {
      _c.animateTo(1, duration: widget.fadeIn, curve: AppMotion.lineOut);
    } else {
      _c.animateTo(0, duration: AppMotion.micro, curve: AppMotion.lineIn);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget child = FadeTransition(opacity: _c, child: widget.child);
    if (widget.rise > 0) {
      child = PaintShift(
        animation: _c,
        offset: (_) => widget.on && _c.isAnimating
            ? Offset(0, widget.rise * (1 - _c.value))
            : Offset.zero,
        child: child,
      );
    }
    // Hidden, it takes no taps, isn't read and can't hold or take focus.
    return ExcludeFocus(
      excluding: !widget.on,
      child: IgnorePointer(
        ignoring: !widget.on,
        child: ExcludeSemantics(excluding: !widget.on, child: child),
      ),
    );
  }
}

/// Shows [child] with a pop (scale 0.6 → 1 and a fade, 160 ms on
/// [AppMotion.lineOut]) when [shown] turns true; at once with reduced
/// motion. Its own layer.
class _Pop extends StatefulWidget {
  final bool shown;
  final Widget child;

  const _Pop({super.key, required this.shown, required this.child});

  @override
  State<_Pop> createState() => _PopState();
}

class _PopState extends State<_Pop> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final CurvedAnimation _curve;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: AppMotion.crossFade,
      value: widget.shown ? 1 : 0,
    );
    _curve = CurvedAnimation(parent: _c, curve: AppMotion.lineOut);
    _scale = Tween(begin: 0.6, end: 1.0).animate(_curve);
  }

  @override
  void didUpdateWidget(_Pop old) {
    super.didUpdateWidget(old);
    if (old.shown == widget.shown) return;
    if (!widget.shown || AppMotion.isReduced(context)) {
      _c.value = widget.shown ? 1 : 0;
    } else {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _curve.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: FadeTransition(
      opacity: _curve,
      child: ScaleTransition(scale: _scale, child: widget.child),
    ),
  );
}

/// The restore's steps, each ticking when it really ends.
class _StepsView extends StatelessWidget {
  final List<_Step> steps;

  const _StepsView({required this.steps});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final running = steps.indexWhere((s) => s == _Step.running);
    final said = running < 0
        ? RestoreBackupSheet.keepOpen
        : L10n.current.restoreStepSpoken(RestoreBackupSheet.stages[running]);
    return Semantics(
      key: const Key('restoreSteps'),
      container: true,
      liveRegion: true,
      label: said,
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, step) in steps.indexed)
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 36),
                child: Row(
                  children: [
                    _StepMark(step: step),
                    const SizedBox(width: AppSpacing.smd),
                    Expanded(
                      child: Text(
                        RestoreBackupSheet.stages[i],
                        style: LineType.body.copyWith(
                          color: step == _Step.waiting ? muted : ink,
                          fontWeight: step == _Step.running
                              ? FontWeight.w600
                              : null,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 6),
            Text(
              RestoreBackupSheet.keepOpen,
              style: LineType.body.copyWith(color: muted),
            ),
          ],
        ),
      ),
    );
  }
}

/// A step's 20 dp mark: a dashed ring waiting, the progress arc running,
/// an ink disc with a tick that pops when done, an ink ring if it failed.
class _StepMark extends StatelessWidget {
  final _Step step;

  const _StepMark({required this.step});

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface;
    final ground = Theme.of(context).scaffoldBackgroundColor;
    final line = LineTokens.of(context);
    final reduced = AppMotion.isReduced(context);
    return SizedBox.square(
      dimension: 20,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size.square(20),
            painter: _RingPainter(
              color: switch (step) {
                _Step.waiting => line.track,
                _Step.running => line.hair,
                _ => ink,
              },
              dashed: step == _Step.waiting,
              filled: step == _Step.done,
            ),
          ),
          if (step == _Step.running)
            SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(
                // Reduced motion: the arc holds still.
                value: reduced ? 0.3 : null,
                strokeWidth: 2.5,
                strokeCap: StrokeCap.round,
                color: ink,
                backgroundColor: Colors.transparent,
              ),
            ),
          _Pop(
            shown: step == _Step.done,
            child: Icon(Icons.check_rounded, size: 14, color: ground),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final Color color;
  final bool dashed;
  final bool filled;

  const _RingPainter({
    required this.color,
    required this.dashed,
    required this.filled,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    if (filled) {
      canvas.drawCircle(centre, size.width / 2, Paint()..color = color);
      return;
    }
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final rect = Rect.fromCircle(center: centre, radius: size.width / 2 - 3);
    if (!dashed) {
      canvas.drawOval(rect, paint);
      return;
    }
    const dashes = 10;
    const sweep = 2 * 3.141592653589793 / dashes;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(rect, i * sweep, sweep * 0.55, false, paint);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.color != color || old.dashed != dashed || old.filled != filled;
}

/// One row of the compare table.
class _Row {
  final String label;

  /// On this phone before the restore, and in the backup.
  final String before;
  final String backup;

  /// What the phone column shows now.
  final String shown;

  /// The row was counted again after the restore.
  final bool turned;
  final bool checked;
  final bool muted;

  /// The newest expense's day: it cross-fades rather than rolls.
  final bool isDate;

  const _Row({
    required this.label,
    required this.before,
    required this.backup,
    required this.shown,
    this.turned = false,
    this.checked = false,
    this.muted = false,
    this.isDate = false,
  });

  String get spoken => !turned
      ? L10n.current.restoreRowSpoken(label, shown, backup)
      : checked || shown == backup
      ? L10n.current.restoreRowSpokenSame(label, shown, before)
      : L10n.current.restoreRowSpokenTurned(label, shown, before, backup);
}

/// Two columns of counts, the phone's and the backup's, end-aligned under
/// their headings; each row is read as one sentence. With [ticks], a
/// 20 dp column at the start holds each row's check from the first frame.
class _CompareTable extends StatelessWidget {
  final List<_Row> rows;
  final bool ticks;
  final String? phoneHead;

  /// The ending was settled at once: rolls and fades start at rest.
  final bool settled;

  const _CompareTable({
    required this.rows,
    required this.ticks,
    this.phoneHead,
    this.settled = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final phoneHead = this.phoneHead ?? context.l10n.restoreHeadPhone;
    final head = LineType.meta.copyWith(
      color: muted,
      fontWeight: FontWeight.w600,
    );
    final figure = LineType.body.copyWith(
      color: ink,
      fontWeight: FontWeight.w600,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    // At large text sizes the label takes its own line, above the two
    // figures, so no word breaks inside itself.
    final stacked =
        ticks && MediaQuery.textScalerOf(context).scale(14) >= 14 * 1.5;
    Widget line(Widget? tick, String a, Widget b, Widget c, TextStyle label) {
      final mark = [
        SizedBox.square(dimension: 20, child: tick),
        const SizedBox(width: AppSpacing.sm),
      ];
      if (stacked) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (a.isNotEmpty)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ...mark,
                    Expanded(child: Text(a, style: label)),
                  ],
                ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(width: 20 + AppSpacing.sm),
                  Expanded(child: b),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: c),
                ],
              ),
            ],
          ),
        );
      }
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (ticks) ...mark,
            Expanded(flex: 5, child: Text(a, style: label)),
            const SizedBox(width: AppSpacing.sm),
            Expanded(flex: 4, child: b),
            const SizedBox(width: AppSpacing.sm),
            Expanded(flex: 4, child: c),
          ],
        ),
      );
    }

    Widget end(String text, TextStyle style) =>
        Text(text, style: style, textAlign: TextAlign.end);

    Widget phone(int i, _Row r) {
      // Colour changes at once (muted while it's replaced).
      final style = r.muted ? figure.copyWith(color: muted) : figure;
      final key = ValueKey(('phone', i, settled));
      if (!ticks) return end(r.shown, style);
      if (r.isDate) {
        return FadeSwap(
          key: key,
          swapKey: r.shown,
          alignment: AlignmentDirectional.topEnd,
          child: end(r.shown, style),
        );
      }
      return Align(
        alignment: AlignmentDirectional.topEnd,
        child: RepaintBoundary(
          child: RollingText(r.shown, key: key, style: style),
        ),
      );
    }

    return Column(
      key: const Key('restoreCompare'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: line(
            null,
            '',
            ticks
                ? FadeSwap(
                    key: ValueKey(('head', settled)),
                    swapKey: phoneHead,
                    alignment: AlignmentDirectional.topEnd,
                    child: end(phoneHead, head),
                  )
                : end(phoneHead, head),
            end(context.l10n.restoreHeadBackup, head),
            head,
          ),
        ),
        Divider(height: 1, color: theme.dividerColor),
        for (final (i, r) in rows.indexed)
          Semantics(
            container: true,
            label: r.spoken,
            child: ExcludeSemantics(
              child: line(
                _Pop(
                  key: ValueKey(('check', i, settled)),
                  shown: r.checked,
                  child: Icon(Icons.check_rounded, size: 18, color: ink),
                ),
                r.label,
                phone(i, r),
                end(r.backup, figure),
                LineType.body.copyWith(color: ink),
              ),
            ),
          ),
      ],
    );
  }
}
