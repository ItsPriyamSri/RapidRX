import 'dart:async';

import '../../core/l10n/app_strings.dart';
import '../../platform/network_status.dart';
import '../../platform/notices.dart';
import '../caregiver/whatsapp_alerts.dart';
import '../medicines/medicine_store.dart';
import 'sync_queue.dart';

/// Watches the connection, and when it comes back drains the queue.
///
/// Save first, sync later: a session recorded with no signal is kept on the
/// phone and the person carries on. Nothing that arrives later changes a
/// schedule on its own.
class SyncService {
  SyncService({
    required this.queue,
    required this.network,
    required this.notices,
    required this.strings,
    this.store,
    this.alerts,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final SyncQueue queue;
  final NetworkStatus network;
  final Notices notices;
  AppStrings strings;

  final MedicineStore? store;
  final WhatsAppAlerts? alerts;
  final DateTime Function() _clock;

  StreamSubscription<bool>? _sub;
  bool _draining = false;
  bool _toldOffline = false;

  void start() {
    _sub ??= network.changes.listen((online) {
      if (online) drainNow();
    });
  }

  Future<void> dispose() async => _sub?.cancel();

  /// Once per session: the banner on screen, and one notification.
  Future<void> savedOffline() async {
    if (_toldOffline) return;
    _toldOffline = true;
    await notices.show(
      NoticeIds.offline,
      strings.offlineTitle,
      strings.offlineSaved,
    );
  }

  Future<void> enqueue(SyncJob job) async {
    await queue.add(job);
    if (await network.isOnline()) unawaited(drainNow());
  }

  Future<DrainReport?> drainNow() async {
    if (_draining || queue.isEmpty) return null;
    _draining = true;
    try {
      final report = await queue.drain(_handlers, now: _clock());
      if (report.allSynced) {
        _toldOffline = false;
        await notices.show(
          NoticeIds.synced,
          strings.allSyncedTitle,
          strings.allSynced,
        );
      }
      return report;
    } finally {
      _draining = false;
    }
  }

  Map<String, Future<JobResult> Function(SyncJob)> get _handlers => {
    // The online handwriting read and PM-JAY lookup are gone: a job queued
    // by an older build is dropped, never left waiting forever.
    'gemini': (_) async => JobResult.failed,
    'pmjay': (_) async => JobResult.failed,
    'alert': _alert,
  };

  Future<JobResult> _alert(SyncJob job) async {
    final r = await (alerts ?? WhatsAppAlerts()).sendAutomatic(
      job.payload['to']! as String,
      job.payload['body']! as String,
    );
    if (r.sent) return JobResult.done;
    return r.retryable ? JobResult.retry : JobResult.failed;
  }
}
