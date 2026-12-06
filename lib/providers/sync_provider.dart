import 'package:flutter/foundation.dart';
import '../models/task.dart';
import '../services/firestore_service.dart';
import '../services/local_storage_service.dart';
import 'task_provider.dart';
import 'stats_provider.dart';

/// Coordinates cloud sync of tasks and sessions with Firestore.
///
/// All Firestore calls no-op when no user is signed in (see
/// [FirestoreService]), so callers don't need to guard on auth state.
///
/// Each change is pushed on its own (one document write), and a full merge
/// runs when the user becomes eligible to sync — see [syncOnLogin].
class SyncProvider extends ChangeNotifier {
  final FirestoreService _firestore;
  final LocalStorageService _storage;

  /// uid whose data this device's local store was last merged with. Used to
  /// clear local data on sign-out so it doesn't leak into another account.
  static const String _syncedUidKey = 'syncedUid';

  SyncProvider(this._storage, {FirestoreService? firestore})
      : _firestore = firestore ?? FirestoreService();

  bool _isSyncing = false;
  DateTime? _lastSyncedAt;
  String? _syncError;

  bool get isSyncing => _isSyncing;
  DateTime? get lastSyncedAt => _lastSyncedAt;
  String? get syncError => _syncError;

  /// The account this device's data was last synced with, if any.
  String? get syncedUid => _storage.getSetting(_syncedUidKey) as String?;

  /// Merges local and cloud data, then uploads only what the cloud is
  /// missing so both sides converge.
  ///
  /// - Sessions are append-only: union by id.
  /// - Tasks: union by id; on a collision the copy with the later
  ///   `updatedAt` wins.
  /// - Deletions: a task deleted on any device (a tombstone, in the cloud or
  ///   still pending locally) is removed everywhere.
  Future<void> syncOnLogin(
    TaskProvider taskProvider,
    StatsProvider statsProvider,
  ) async {
    final uid = _firestore.userId;
    if (uid == null || _isSyncing) return;
    _isSyncing = true;
    _syncError = null;
    notifyListeners();

    try {
      final localTombstones = _storage.getTaskTombstones();
      final merge = mergeTasks(
        local: _storage.getAllTasks(),
        localTombstones: localTombstones,
        cloud: await _firestore.fetchTasks(),
      );
      await _storage.saveAllTasks(merge.tasks);

      final cloudSessions = await _firestore.fetchSessionsFromCloud();
      final localSessions = _storage.getAllSessions();
      final cloudIds = cloudSessions.map((s) => s.id).toSet();
      final localIds = localSessions.map((s) => s.id).toSet();
      for (final cloud in cloudSessions) {
        if (!localIds.contains(cloud.id)) await _storage.saveSession(cloud);
      }

      taskProvider.reload();
      statsProvider.loadSessions();

      await _firestore.writeTaskChanges(
        tasks: merge.toUpload,
        tombstones: merge.tombstonesToUpload,
      );
      await _firestore.uploadSessions(
        localSessions.where((s) => !cloudIds.contains(s.id)),
      );

      // The cloud now knows about these local deletions.
      await _storage.removeTaskTombstones(localTombstones.keys);
      await _storage.saveSetting(_syncedUidKey, uid);
      _lastSyncedAt = DateTime.now();
    } catch (e) {
      _syncError = e.toString();
      debugPrint('SyncProvider.syncOnLogin error: $e');
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  /// Pure merge of local and cloud task state (see [syncOnLogin]).
  @visibleForTesting
  static TaskMerge mergeTasks({
    required List<Task> local,
    required Map<String, DateTime> localTombstones,
    required CloudTasks cloud,
  }) {
    final deleted = {...cloud.tombstones.keys, ...localTombstones.keys};
    final merged = <String, Task>{
      for (final t in local)
        if (!deleted.contains(t.id)) t.id: t,
    };
    final cloudById = {for (final t in cloud.tasks) t.id: t};
    for (final c in cloud.tasks) {
      if (deleted.contains(c.id)) continue;
      final l = merged[c.id];
      if (l == null || c.updatedAt.isAfter(l.updatedAt)) merged[c.id] = c;
    }
    final toUpload = merged.values.where((t) {
      final c = cloudById[t.id];
      return c == null || t.updatedAt.isAfter(c.updatedAt);
    }).toList();
    final tombstonesToUpload = {
      for (final e in localTombstones.entries)
        if (!cloud.tombstones.containsKey(e.key)) e.key: e.value,
    };
    return TaskMerge(merged.values.toList(), toUpload, tombstonesToUpload);
  }

  /// Pushes one created or changed task to the cloud.
  Future<void> pushTask(Task task) async {
    try {
      await _firestore.upsertTask(task);
      _lastSyncedAt = DateTime.now();
    } catch (e) {
      _syncError = e.toString();
      debugPrint('SyncProvider.pushTask error: $e');
      notifyListeners();
    }
  }

  /// Pushes one deletion to the cloud. If it fails, the local tombstone stays
  /// and the next [syncOnLogin] delivers it.
  Future<void> pushTaskDeletion(String id, DateTime deletedAt) async {
    try {
      await _firestore.deleteTask(id, deletedAt);
      await _storage.removeTaskTombstones([id]);
      _lastSyncedAt = DateTime.now();
    } catch (e) {
      _syncError = e.toString();
      debugPrint('SyncProvider.pushTaskDeletion error: $e');
      notifyListeners();
    }
  }

  /// Pushes a single completed session to the cloud.
  Future<void> pushSession(PomodoroSession session) async {
    try {
      await _firestore.syncSessionToCloud(session);
      _lastSyncedAt = DateTime.now();
    } catch (e) {
      _syncError = e.toString();
      debugPrint('SyncProvider.pushSession error: $e');
      notifyListeners();
    }
  }

  /// Call before signing out. If this device's data belongs to [uid]'s cloud
  /// account, it is removed from the device (it stays in the cloud), so the
  /// next account to sign in here doesn't receive it. Returns true if local
  /// data was cleared.
  Future<bool> clearLocalDataFor(
    String uid,
    TaskProvider taskProvider,
    StatsProvider statsProvider,
  ) async {
    if (syncedUid != uid) return false;
    await _storage.clearTasksAndSessions();
    await _storage.removeTaskTombstones(
        _storage.getTaskTombstones().keys.toList());
    await _storage.deleteSetting(_syncedUidKey);
    taskProvider.reload();
    statsProvider.loadSessions();
    return true;
  }

  /// Forgets which account this device was synced with (e.g. after the
  /// account was deleted) without touching local data.
  Future<void> forgetSyncedAccount() => _storage.deleteSetting(_syncedUidKey);
}

class TaskMerge {
  /// The merged task list to keep locally.
  final List<Task> tasks;

  /// Tasks the cloud is missing or holds an older copy of.
  final List<Task> toUpload;

  /// Local deletions the cloud hasn't recorded yet.
  final Map<String, DateTime> tombstonesToUpload;

  const TaskMerge(this.tasks, this.toUpload, this.tombstonesToUpload);
}
