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
/// Conflict resolution is intentionally simple (last-write-wins) to keep it
/// approachable — see [syncOnLogin] for details.
class SyncProvider extends ChangeNotifier {
  final FirestoreService _firestore = FirestoreService();
  final LocalStorageService _storage;

  SyncProvider(this._storage);

  bool _isSyncing = false;
  DateTime? _lastSyncedAt;
  String? _syncError;

  bool get isSyncing => _isSyncing;
  DateTime? get lastSyncedAt => _lastSyncedAt;
  String? get syncError => _syncError;

  /// Merges local and cloud data on sign-in, then pushes the merged result
  /// back up so both sides converge.
  ///
  /// Merge strategy (last-write-wins):
  /// - Sessions are append-only: any cloud session whose id isn't present
  ///   locally is added.
  /// - Tasks are unioned by id; on an id collision the copy with the later
  ///   timestamp (`completedAt ?? createdAt`) wins.
  Future<void> syncOnLogin(
    TaskProvider taskProvider,
    StatsProvider statsProvider,
  ) async {
    _isSyncing = true;
    _syncError = null;
    notifyListeners();

    try {
      // --- Tasks: union by id, later timestamp wins on collision. ---
      final cloudTasks = await _firestore.fetchTasksFromCloud();
      final localTasks = _storage.getAllTasks();
      final mergedTasks = <String, Task>{
        for (final t in localTasks) t.id: t,
      };
      for (final cloud in cloudTasks) {
        final local = mergedTasks[cloud.id];
        if (local == null || _taskTimestamp(cloud).isAfter(_taskTimestamp(local))) {
          mergedTasks[cloud.id] = cloud;
        }
      }
      final mergedTaskList = mergedTasks.values.toList();
      await _storage.saveAllTasks(mergedTaskList);

      // --- Sessions: append-only union by id. ---
      final cloudSessions = await _firestore.fetchSessionsFromCloud();
      final localSessions = _storage.getAllSessions();
      final localSessionIds = localSessions.map((s) => s.id).toSet();
      for (final cloud in cloudSessions) {
        if (!localSessionIds.contains(cloud.id)) {
          await _storage.saveSession(cloud);
        }
      }
      final mergedSessions = _storage.getAllSessions();

      // Refresh in-memory providers from the merged local store.
      taskProvider.reload();
      statsProvider.loadSessions();

      // Push the merged sets back to the cloud so both sides match.
      await _firestore.syncAllTasks(mergedTaskList);
      await _firestore.syncAllSessions(mergedSessions);

      _lastSyncedAt = DateTime.now();
    } catch (e) {
      _syncError = e.toString();
      debugPrint('SyncProvider.syncOnLogin error: $e');
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  DateTime _taskTimestamp(Task t) => t.completedAt ?? t.createdAt;

  /// Pushes the full task set to the cloud. Called after any task mutation.
  Future<void> pushAllTasks(List<Task> tasks) async {
    try {
      await _firestore.syncAllTasks(tasks);
      _lastSyncedAt = DateTime.now();
    } catch (e) {
      _syncError = e.toString();
      debugPrint('SyncProvider.pushAllTasks error: $e');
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
}
