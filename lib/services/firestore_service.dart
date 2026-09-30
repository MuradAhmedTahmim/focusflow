import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/task.dart';
import '../models/pomodoro_session.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Firestore rejects batches with more than 500 writes.
  static const int _maxBatchWrites = 500;

  String? get _userId => FirebaseAuth.instance.currentUser?.uid;

  CollectionReference<Map<String, dynamic>> get _tasksCollection {
    return _db.collection('users').doc(_userId).collection('tasks');
  }

  CollectionReference<Map<String, dynamic>> get _sessionsCollection {
    return _db.collection('users').doc(_userId).collection('sessions');
  }

  Future<void> syncTaskToCloud(Task task) async {
    if (_userId == null) return;
    await _tasksCollection.doc(task.id).set(task.toJson());
  }

  Future<void> deleteTaskFromCloud(String taskId) async {
    if (_userId == null) return;
    await _tasksCollection.doc(taskId).delete();
  }

  Future<List<Task>> fetchTasksFromCloud() async {
    if (_userId == null) return [];
    final snapshot = await _tasksCollection.get();
    return snapshot.docs.map((doc) => Task.fromJson(doc.data())).toList();
  }

  /// Makes the cloud task set match [tasks]: upserts every task and deletes
  /// cloud tasks that no longer exist locally.
  Future<void> syncAllTasks(List<Task> tasks) async {
    if (_userId == null) return;
    await _mirror(
      _tasksCollection,
      {for (final t in tasks) t.id: t.toJson()},
    );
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

  Future<void> syncAllSessions(List<PomodoroSession> sessions) async {
    if (_userId == null) return;
    await _mirror(
      _sessionsCollection,
      {for (final s in sessions) s.id: s.toJson()},
    );
  }

  /// Permanently deletes all of the signed-in user's cloud data.
  Future<void> deleteAllUserData() async {
    final uid = _userId;
    if (uid == null) return;
    await _mirror(_tasksCollection, const {});
    await _mirror(_sessionsCollection, const {});
    await _db.collection('users').doc(uid).delete();
  }

  /// Writes [docs] (id -> data) to [collection] and deletes any other
  /// documents there, split into batches under Firestore's write limit.
  Future<void> _mirror(
    CollectionReference<Map<String, dynamic>> collection,
    Map<String, Map<String, dynamic>> docs,
  ) async {
    final existing = await collection.get();
    final ops = <void Function(WriteBatch)>[
      for (final doc in existing.docs)
        if (!docs.containsKey(doc.id)) (b) => b.delete(doc.reference),
      for (final entry in docs.entries)
        (b) => b.set(collection.doc(entry.key), entry.value),
    ];
    for (var i = 0; i < ops.length; i += _maxBatchWrites) {
      final batch = _db.batch();
      for (final op in ops.skip(i).take(_maxBatchWrites)) {
        op(batch);
      }
      await batch.commit();
    }
  }
}
