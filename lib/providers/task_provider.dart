import 'package:flutter/foundation.dart';
import '../models/task.dart';
import '../services/local_storage_service.dart';

class TaskProvider extends ChangeNotifier {
  final LocalStorageService _storage;
  List<Task> _tasks = [];

  // Invoked after a task is created or changed, and after one is deleted, so
  // a listener (e.g. SyncProvider) can push just that change to the cloud.
  void Function(Task task)? onTaskSaved;
  void Function(String id, DateTime deletedAt)? onTaskDeleted;

  TaskProvider(this._storage) {
    _loadTasks();
  }

  List<Task> get tasks => _tasks;

  List<String> get categories {
    final cats = _tasks.map((t) => t.category).toSet().toList();
    cats.sort();
    return cats;
  }

  Task? _find(String id) {
    for (final t in _tasks) {
      if (t.id == id) return t;
    }
    return null;
  }

  void _loadTasks() {
    _tasks = _storage.getAllTasks();
    _tasks.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    notifyListeners();
  }

  /// Reloads tasks from local storage (e.g. after a cloud-sync merge).
  void reload() => _loadTasks();

  Future<void> _save(Task task) async {
    task.touch();
    await _storage.saveTask(task);
    notifyListeners();
    onTaskSaved?.call(task);
  }

  Future<void> addTask(String title, {String category = 'General'}) async {
    final task = Task(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      category: category,
    );
    _tasks.insert(0, task);
    await _save(task);
  }

  /// Puts back a task that was just deleted (the snackbar "Undo").
  Future<void> restoreTask(Task task) async {
    if (_find(task.id) != null) return;
    _tasks.add(task);
    _tasks.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    await _storage.removeTaskTombstones([task.id]);
    await _save(task);
  }

  Future<void> toggleTask(String id) async {
    final task = _find(id);
    if (task == null) return;
    task.isCompleted = !task.isCompleted;
    task.completedAt = task.isCompleted ? DateTime.now() : null;
    await _save(task);
  }

  Future<void> deleteTask(String id) async {
    if (_find(id) == null) return;
    _tasks.removeWhere((t) => t.id == id);
    final deletedAt = DateTime.now();
    await _storage.deleteTask(id);
    // Remembered until the next successful sync so the deletion reaches the
    // cloud even if this device is offline right now.
    await _storage.addTaskTombstone(id, deletedAt);
    notifyListeners();
    onTaskDeleted?.call(id, deletedAt);
  }

  /// Adds a pomodoro to [taskId]. Does nothing if the task no longer exists
  /// (e.g. it was deleted while the timer was running).
  Future<void> incrementPomodoro(String taskId) async {
    final task = _find(taskId);
    if (task == null) return;
    task.pomodorosCompleted++;
    await _save(task);
  }

  Future<void> updateTaskTitle(String id, String newTitle) async {
    final task = _find(id);
    if (task == null) return;
    task.title = newTitle;
    await _save(task);
  }

  /// Moves every task in category [from] to [to] (used when a category is
  /// deleted).
  Future<void> moveCategory(String from, String to) async {
    for (final task in _tasks.where((t) => t.category == from).toList()) {
      task.category = to;
      await _save(task);
    }
  }
}
