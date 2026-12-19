/// Keeps the scheduled mornings and evening summaries current after a save
/// made outside the app while it isn't running.
///
/// ```dart
/// await SummariesRefresh(service: s, settings: repo.loadSettings).refresh();
/// ```
///
/// The app re-schedules them from its buses (`NotificationBloc`), and a
/// save handed to the app goes through those. A save another engine writes
/// alone (a widget button, a notification row, a shortcut, a tile) never
/// reaches them, so that engine's refresh runs [SummariesRefreshSink]: the
/// evening says what was recorded, and tomorrow's morning its figure.
/// Registered only in engines that are not the app.
library;

import '../../settings/domain/entities/app_settings.dart';
import '../../settings/domain/services/notification_service.dart';
import '../domain/outside_snapshot.dart';
import '../outside_surfaces.dart';

class SummariesRefresh {
  final NotificationService _service;
  final Future<AppSettings> Function() _settings;

  const SummariesRefresh({
    required NotificationService service,
    required Future<AppSettings> Function() settings,
  }) : _service = service,
       _settings = settings;

  /// Rebuilds the mornings and evenings with the figures as they are now.
  Future<void> refresh() async => _service.refreshSummaries(await _settings());
}

/// [SummariesRefresh] as a sink of every refresh in its engine.
class SummariesRefreshSink implements OutsideSurfaceSink {
  final SummariesRefresh summaries;
  const SummariesRefreshSink(this.summaries);

  @override
  String get name => 'summaries';

  @override
  Future<void> publish(OutsideSnapshot snapshot) => summaries.refresh();
}
