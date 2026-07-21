import 'package:flutter/foundation.dart';
import '../models/task.dart';
import '../services/local_storage_service.dart';

class TaskProvider extends ChangeNotifier {
  final LocalStorageService _storage;
  List<Task> _tasks = [];
  String _selectedCategory = 'All';

  // Invoked after any task mutation so a listener (e.g. SyncProvider) can
  // push the current task set to the cloud.
  VoidCallback? onTasksChanged;

  TaskProvider(this._storage) {
    _loadTasks();
  }

  List<Task> get tasks => _tasks;
  List<Task> get pendingTasks => _filteredTasks.where((t) => !t.isCompleted).toList();
  List<Task> get completedTasks => _filteredTasks.where((t) => t.isCompleted).toList();
  int get todayPomodoros => _tasks.fold(0, (sum, t) => sum + t.pomodorosCompleted);
  String get selectedCategory => _selectedCategory;

  List<Task> get _filteredTasks {
    if (_selectedCategory == 'All') return _tasks;
    return _tasks.where((t) => t.category == _selectedCategory).toList();
  }

  List<String> get categories {
    final cats = _tasks.map((t) => t.category).toSet().toList();
    cats.sort();
    return cats;
  }

  void setCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  void _loadTasks() {
    _tasks = _storage.getAllTasks();
    _tasks.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    notifyListeners();
  }

  /// Reloads tasks from local storage (e.g. after a cloud-sync merge).
  void reload() => _loadTasks();

  Future<void> addTask(String title, {String category = 'General'}) async {
    final task = Task(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      category: category,
    );
    _tasks.insert(0, task);
    await _storage.saveTask(task);
    notifyListeners();
    onTasksChanged?.call();
  }

  Future<void> toggleTask(String id) async {
    final task = _tasks.firstWhere((t) => t.id == id);
    task.isCompleted = !task.isCompleted;
    task.completedAt = task.isCompleted ? DateTime.now() : null;
    await _storage.saveTask(task);
    notifyListeners();
    onTasksChanged?.call();
  }

  Future<void> deleteTask(String id) async {
    _tasks.removeWhere((t) => t.id == id);
    await _storage.deleteTask(id);
    notifyListeners();
    onTasksChanged?.call();
  }

  Future<void> incrementPomodoro(String taskId) async {
    final task = _tasks.firstWhere((t) => t.id == taskId);
    task.pomodorosCompleted++;
    await _storage.saveTask(task);
    notifyListeners();
    onTasksChanged?.call();
  }

  Future<void> updateTaskTitle(String id, String newTitle) async {
    final task = _tasks.firstWhere((t) => t.id == id);
    task.title = newTitle;
    await _storage.saveTask(task);
    notifyListeners();
    onTasksChanged?.call();
  }
}
