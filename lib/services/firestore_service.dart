import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/task.dart';
import '../models/pomodoro_session.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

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

  Future<void> syncAllTasks(List<Task> tasks) async {
    if (_userId == null) return;
    final batch = _db.batch();
    final existing = await _tasksCollection.get();
    for (final doc in existing.docs) {
      batch.delete(doc.reference);
    }
    for (final task in tasks) {
      batch.set(_tasksCollection.doc(task.id), task.toJson());
    }
    await batch.commit();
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
    final batch = _db.batch();
    final existing = await _sessionsCollection.get();
    for (final doc in existing.docs) {
      batch.delete(doc.reference);
    }
    for (final session in sessions) {
      batch.set(_sessionsCollection.doc(session.id), session.toJson());
    }
    await batch.commit();
  }
}
