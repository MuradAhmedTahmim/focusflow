import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/task.dart';
import '../providers/task_provider.dart';
import '../providers/timer_provider.dart';
import '../widgets/task_tile.dart';
import '../widgets/task_input.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  String? _selectedCategory;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Tasks',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: Consumer<TaskProvider>(
        builder: (context, taskProvider, child) {
          final categories = taskProvider.categories;
          // select (not watch) so the list doesn't rebuild on every timer tick.
          final activeTaskId =
              context.select<TimerProvider, String?>((t) => t.activeTaskId);
          var pendingTasks =
              taskProvider.tasks.where((t) => !t.isCompleted).toList();
          var completedTasks =
              taskProvider.tasks.where((t) => t.isCompleted).toList();

          // The filtered category may have been deleted or emptied.
          final filter =
              categories.contains(_selectedCategory) ? _selectedCategory : null;
          if (filter != null) {
            pendingTasks = pendingTasks
                .where((t) => t.category == filter)
                .toList();
            completedTasks = completedTasks
                .where((t) => t.category == filter)
                .toList();
          }

          if (taskProvider.tasks.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.task_alt, size: 64, color: Colors.grey.shade300),
                  const SizedBox(height: 16),
                  Text(
                    'No tasks yet',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey.shade500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tap + to add your first task',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade400,
                    ),
                  ),
                ],
              ),
            );
          }

          return Column(
            children: [
              if (categories.length > 1)
                _buildCategoryFilter(categories, filter),
              Expanded(
                child: ListView(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  children: [
                    if (pendingTasks.isNotEmpty) ...[
                      _buildSectionHeader('To Do', pendingTasks.length),
                      const SizedBox(height: 8),
                      ...pendingTasks.map((task) => TaskTile(
                            task: task,
                            isActiveTask: task.id == activeTaskId,
                            onToggle: () {
                              // A finished task shouldn't keep collecting
                              // pomodoros, so unlink it from the timer.
                              if (task.id == activeTaskId) {
                                context
                                    .read<TimerProvider>()
                                    .setActiveTask(null);
                              }
                              taskProvider.toggleTask(task.id);
                            },
                            onDelete: () => _deleteWithUndo(taskProvider, task),
                            onSetActive: () {
                              context
                                  .read<TimerProvider>()
                                  .setActiveTask(task.id);
                            },
                          )),
                    ],
                    if (completedTasks.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      _buildSectionHeader(
                        'Completed',
                        completedTasks.length,
                        trailing: TextButton.icon(
                          onPressed: () => _clearCompleted(
                              taskProvider, List.of(completedTasks)),
                          icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                          label: const Text('Clear all'),
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.grey.shade600,
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...completedTasks.map((task) => TaskTile(
                            task: task,
                            isActiveTask: false,
                            onToggle: () => taskProvider.toggleTask(task.id),
                            onDelete: () => _deleteWithUndo(taskProvider, task),
                            onSetActive: null,
                          )),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddTask(context),
        backgroundColor: Theme.of(context).colorScheme.primary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildCategoryFilter(List<String> categories, String? filter) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          _buildFilterChip('All', filter == null, () {
            setState(() => _selectedCategory = null);
          }),
          ...categories.map((cat) => Padding(
                padding: const EdgeInsets.only(left: 8),
                child: _buildFilterChip(cat, filter == cat, () {
                  setState(() => _selectedCategory = cat);
                }),
              )),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? Theme.of(context).colorScheme.primary
              : Theme.of(context).colorScheme.primary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Theme.of(context).colorScheme.primary,
            fontWeight: FontWeight.w500,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, int count, {Widget? trailing}) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            '$count',
            style: TextStyle(
              fontSize: 12,
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        if (trailing != null) ...[const Spacer(), trailing],
      ],
    );
  }

  Future<void> _clearCompleted(
      TaskProvider taskProvider, List<Task> tasks) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear completed tasks?'),
        content: Text(tasks.length == 1
            ? '1 completed task will be deleted.'
            : '${tasks.length} completed tasks will be deleted.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    for (final task in tasks) {
      await taskProvider.deleteTask(task.id);
    }
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      content: Text(tasks.length == 1
          ? '1 task deleted'
          : '${tasks.length} tasks deleted'),
      action: SnackBarAction(
        label: 'Undo',
        onPressed: () async {
          for (final task in tasks) {
            await taskProvider.restoreTask(task);
          }
        },
      ),
    ));
  }

  void _deleteWithUndo(TaskProvider taskProvider, Task task) {
    final messenger = ScaffoldMessenger.of(context);
    taskProvider.deleteTask(task.id);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      content: Text('"${task.title}" deleted'),
      action: SnackBarAction(
        label: 'Undo',
        onPressed: () => taskProvider.restoreTask(task),
      ),
    ));
  }

  void _showAddTask(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => TaskInput(
        onSubmit: (title, {String? category}) {
          context.read<TaskProvider>().addTask(title, category: category ?? 'General');
        },
      ),
    );
  }
}
