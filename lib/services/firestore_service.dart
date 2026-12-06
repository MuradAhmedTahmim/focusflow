import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/task.dart';
import '../models/pomodoro_session.dart';

/// What the cloud holds for the signed-in user's tasks: live tasks, plus
/// tombstones (id -> deletion time) for tasks deleted on some device.
class CloudTasks {
  final List<Task> tasks;
  final Map<String, DateTime> tombstones;
  const CloudTasks(this.tasks, this.tombstones);
}

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Firestore rejects batches with more than 500 writes.
  static const int _maxBatchWrites = 500;

  String? get _userId => FirebaseAuth.instance.currentUser?.uid;

  /// The signed-in user's uid, or null.
  String? get userId => _userId;

  CollectionReference<Map<String, dynamic>> get _tasksCollection {
    return _db.collection('users').doc(_userId).collection('tasks');
  }

  CollectionReference<Map<String, dynamic>> get _sessionsCollection {
    return _db.collection('users').doc(_userId).collection('sessions');
  }

  static Map<String, dynamic> _tombstone(String id, DateTime deletedAt) => {
        'id': id,
        'deleted': true,
        'deletedAt': deletedAt.toIso8601String(),
      };

  Future<void> upsertTask(Task task) async {
    if (_userId == null) return;
    await _tasksCollection.doc(task.id).set(task.toJson());
  }

  /// Replaces the task with a tombstone, so other devices learn it was
  /// deleted instead of uploading their copy again.
  Future<void> deleteTask(String id, DateTime deletedAt) async {
    if (_userId == null) return;
    await _tasksCollection.doc(id).set(_tombstone(id, deletedAt));
  }

  Future<CloudTasks> fetchTasks() async {
    if (_userId == null) return const CloudTasks([], {});
    final snapshot = await _tasksCollection.get();
    final tasks = <Task>[];
    final tombstones = <String, DateTime>{};
    for (final doc in snapshot.docs) {
      final data = doc.data();
      if (data['deleted'] == true) {
        tombstones[doc.id] = DateTime.parse(data['deletedAt'] as String);
      } else {
        tasks.add(Task.fromJson(data));
      }
    }
    return CloudTasks(tasks, tombstones);
  }

  /// Writes only the given changes: [tasks] are upserted and [tombstones]
  /// replace their task documents.
  Future<void> writeTaskChanges({
    Iterable<Task> tasks = const [],
    Map<String, DateTime> tombstones = const {},
  }) async {
    if (_userId == null) return;
    final collection = _tasksCollection;
    await _commit([
      for (final t in tasks)
        (b) => b.set(collection.doc(t.id), t.toJson()),
      for (final e in tombstones.entries)
        (b) => b.set(collection.doc(e.key), _tombstone(e.key, e.value)),
    ]);
  }

  Future<void> syncSessionToCloud(PomodoroSession session) async {
    if (_userId == null) return;
    await _sessionsCollection.doc(session.id).set(session.toJson());
  }

  Future<List<PomodoroSession>> fetchSessionsFromCloud() async {
    if (_userId == null) return [];
    final snapshot = await _sessionsCollection.get();
    return snapshot.docs
        .map((doc) => PomodoroSession.fromJson(doc.data()))
        .toList();
  }

  /// Uploads [sessions] (sessions never change once recorded, so callers
  /// pass only the ones the cloud is missing).
  Future<void> uploadSessions(Iterable<PomodoroSession> sessions) async {
    if (_userId == null) return;
    final collection = _sessionsCollection;
    await _commit([
      for (final s in sessions)
        (b) => b.set(collection.doc(s.id), s.toJson()),
    ]);
  }

  /// Permanently deletes all of the signed-in user's cloud data.
  Future<void> deleteAllUserData() async {
    final uid = _userId;
    if (uid == null) return;
    for (final collection in [_tasksCollection, _sessionsCollection]) {
      final existing = await collection.get();
      await _commit([
        for (final doc in existing.docs) (b) => b.delete(doc.reference),
      ]);
    }
    await _db.collection('users').doc(uid).delete();
  }

  /// Applies [ops] in batches under Firestore's write limit.
  Future<void> _commit(List<void Function(WriteBatch)> ops) async {
    for (var i = 0; i < ops.length; i += _maxBatchWrites) {
      final batch = _db.batch();
      for (final op in ops.skip(i).take(_maxBatchWrites)) {
        op(batch);
      }
      await batch.commit();
    }
  }
}
