import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

import 'package:focusflow/models/task.dart';
import 'package:focusflow/providers/stats_provider.dart';
import 'package:focusflow/providers/sync_provider.dart';
import 'package:focusflow/providers/task_provider.dart';
import 'package:focusflow/providers/timer_provider.dart';
import 'package:focusflow/services/firestore_service.dart';
import 'package:focusflow/services/local_storage_service.dart';

/// Stands in for Firestore, which needs a Firebase app; these tests never
/// reach the cloud.
class _NoFirestore implements FirestoreService {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

Task task(String id, {required DateTime updatedAt, String title = 't'}) =>
    Task(id: id, title: title, createdAt: DateTime(2026), updatedAt: updatedAt);

void main() {
  late Directory tempDir;
  final storage = LocalStorageService();

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('focusflow_logic');
    Hive.init(tempDir.path);
    await Hive.openBox<Map>('tasks');
    await Hive.openBox('settings');
    await Hive.openBox<Map>('sessions');
  });

  setUp(() async {
    await Hive.box<Map>('tasks').clear();
    await Hive.box('settings').clear();
    await Hive.box<Map>('sessions').clear();
  });

  tearDownAll(() async {
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  group('SyncProvider.mergeTasks', () {
    final old = DateTime(2026, 1, 1);
    final newer = DateTime(2026, 1, 2);

    test('newer copy wins and only changed tasks are uploaded', () {
      final merge = SyncProvider.mergeTasks(
        local: [
          task('a', updatedAt: newer, title: 'local a'),
          task('b', updatedAt: old, title: 'local b'),
          task('c', updatedAt: old),
        ],
        localTombstones: {},
        cloud: CloudTasks([
          task('a', updatedAt: old, title: 'cloud a'),
          task('b', updatedAt: newer, title: 'cloud b'),
          task('c', updatedAt: old),
          task('d', updatedAt: old),
        ], {}),
      );
      final byId = {for (final t in merge.tasks) t.id: t.title};
      expect(byId, {'a': 'local a', 'b': 'cloud b', 'c': 't', 'd': 't'});
      expect(merge.toUpload.map((t) => t.id), ['a']);
      expect(merge.tombstonesToUpload, isEmpty);
    });

    test('a task deleted on another device is not resurrected', () {
      final merge = SyncProvider.mergeTasks(
        local: [task('a', updatedAt: newer)],
        localTombstones: {},
        cloud: CloudTasks([], {'a': old}),
      );
      expect(merge.tasks, isEmpty);
      expect(merge.toUpload, isEmpty);
    });

    test('a task deleted here while offline is removed from the cloud', () {
      final merge = SyncProvider.mergeTasks(
        local: [],
        localTombstones: {'a': newer},
        cloud: CloudTasks([task('a', updatedAt: old)], {}),
      );
      expect(merge.tasks, isEmpty);
      expect(merge.tombstonesToUpload, {'a': newer});
    });
  });

  group('SyncProvider local data owner', () {
    SyncProvider sync() => SyncProvider(storage, firestore: _NoFirestore());

    test('first account to sign in claims the data without asking', () async {
      await TaskProvider(storage).addTask('x');
      final s = sync();
      expect(s.needsOwnerDecision('a'), isFalse);
      await s.claimLocalData('a', 'a@example.com');
      expect(s.ownsLocalData('a'), isTrue);
    });

    test('another account must decide before it can sync', () async {
      await TaskProvider(storage).addTask('x');
      final s = sync();
      await s.claimLocalData('a', 'a@example.com');

      expect(s.needsOwnerDecision('a'), isFalse);
      expect(s.needsOwnerDecision('b'), isTrue);
      expect(s.ownsLocalData('b'), isFalse);
      expect(s.localDataOwnerEmail, 'a@example.com');
    });

    test('keep moves the data to the new account, minus its deletions',
        () async {
      final tasks = TaskProvider(storage);
      await tasks.addTask('x');
      await tasks.addTask('y');
      final s = sync();
      await s.claimLocalData('a', 'a@example.com');
      await tasks.deleteTask(tasks.tasks.first.id); // a's pending deletion

      await s.claimLocalData('b', 'b@example.com');
      expect(s.ownsLocalData('b'), isTrue);
      expect(storage.getAllTasks(), hasLength(1));
      expect(storage.getTaskTombstones(), isEmpty);
    });

    test('remove clears the data and gives the device to the new account',
        () async {
      final tasks = TaskProvider(storage);
      await tasks.addTask('x');
      final s = sync();
      await s.claimLocalData('a', 'a@example.com');

      await s.discardLocalData(
          'b', 'b@example.com', tasks, StatsProvider(storage));
      expect(storage.getAllTasks(), isEmpty);
      expect(tasks.tasks, isEmpty);
      expect(s.ownsLocalData('b'), isTrue);
    });

    test('an empty device needs no decision', () async {
      final s = sync();
      await s.claimLocalData('a', null);
      expect(s.needsOwnerDecision('b'), isFalse);
    });

    test('installs that synced before ownership existed keep their owner',
        () async {
      await TaskProvider(storage).addTask('x');
      await storage.saveSetting('syncedUid', 'a');
      final s = sync();
      expect(s.ownsLocalData('a'), isTrue);
      expect(s.needsOwnerDecision('b'), isTrue);
    });
  });

  group('TaskProvider', () {
    test('incrementPomodoro on a deleted task does nothing', () async {
      final provider = TaskProvider(storage);
      await provider.addTask('x');
      final id = provider.tasks.single.id;
      await provider.deleteTask(id);
      await provider.incrementPomodoro(id); // used to throw StateError
      expect(provider.tasks, isEmpty);
    });

    test('delete records a tombstone and undo restores the task', () async {
      final provider = TaskProvider(storage);
      String? deletedId;
      provider.onTaskDeleted = (id, _) => deletedId = id;
      await provider.addTask('x');
      final t = provider.tasks.single;

      await provider.deleteTask(t.id);
      expect(deletedId, t.id);
      expect(storage.getTaskTombstones().keys, [t.id]);

      await provider.restoreTask(t);
      expect(provider.tasks.single.id, t.id);
      expect(storage.getTaskTombstones(), isEmpty);
      expect(storage.getAllTasks().single.id, t.id);
    });

    test('moveCategory moves tasks to the new category', () async {
      final provider = TaskProvider(storage);
      await provider.addTask('x', category: 'Work');
      await provider.moveCategory('Work', 'General');
      expect(provider.tasks.single.category, 'General');
    });
  });

  group('TimerProvider.restore', () {
    test('records a session that finished while the app was dead', () async {
      final endTime = DateTime.now().subtract(const Duration(minutes: 3));
      await storage.saveSetting('timerState', {
        'state': TimerState.running.index,
        'type': SessionType.work.index,
        'completedPomodoros': 0,
        'activeTaskId': null,
        'startTime':
            endTime.subtract(const Duration(minutes: 25)).toIso8601String(),
        'endTime': endTime.toIso8601String(),
        'remainingSeconds': 0,
        'sessionDuration': 25 * 60,
      });

      final timer = TimerProvider(storage);
      final saved = <PomodoroSession>[];
      timer.onSessionSaved = saved.add;
      timer.restore();

      expect(saved, hasLength(1));
      expect(saved.single.type, SessionType.work);
      expect(saved.single.completedAt, endTime);
      expect(saved.single.durationSeconds, 25 * 60);
      expect(timer.state, TimerState.idle);
      expect(timer.sessionType, SessionType.shortBreak);
      expect(timer.completedPomodoros, 1);
    });

    test('resumes a paused session', () async {
      await storage.saveSetting('timerState', {
        'state': TimerState.paused.index,
        'type': SessionType.work.index,
        'completedPomodoros': 2,
        'activeTaskId': 'task1',
        'startTime': DateTime.now().toIso8601String(),
        'endTime': null,
        'remainingSeconds': 600,
        'sessionDuration': 25 * 60,
      });
      final timer = TimerProvider(storage)..restore();
      expect(timer.state, TimerState.paused);
      expect(timer.remainingSeconds, 600);
      expect(timer.activeTaskId, 'task1');
      expect(timer.completedPomodoros, 2);
    });
  });
}
