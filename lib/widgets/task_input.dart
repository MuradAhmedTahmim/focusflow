import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/constants.dart';
import '../providers/settings_provider.dart';
import '../providers/task_provider.dart';
import '../utils/paywall_helper.dart';

class TaskInput extends StatefulWidget {
  final Function(String, {String category}) onSubmit;

  const TaskInput({super.key, required this.onSubmit});

  @override
  State<TaskInput> createState() => _TaskInputState();
}

class _TaskInputState extends State<TaskInput> {
  final _controller = TextEditingController();
  String _selectedCategory = 'General';

  void _submit() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    widget.onSubmit(text, category: _selectedCategory);
    _controller.clear();
    Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final allCategories = {'General', ...settings.categories}.toList()..sort();

    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'New Task',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: 'What are you working on?',
              filled: true,
              fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
            ),
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                ...allCategories.map((cat) {
                  final isSelected = cat == _selectedCategory;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: InputChip(
                      label: Text(cat, style: TextStyle(fontSize: 13)),
                      selected: isSelected,
                      showCheckmark: false,
                      // 'General' is the fallback category and can't be removed.
                      onDeleted: cat == 'General'
                          ? null
                          : () => _confirmDeleteCategory(context, cat),
                      deleteIcon: const Icon(Icons.close, size: 14),
                      selectedColor:
                          Theme.of(context).colorScheme.primary.withValues(alpha: 0.15),
                      labelStyle: TextStyle(
                        color: isSelected
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                        fontWeight:
                            isSelected ? FontWeight.w600 : FontWeight.w400,
                      ),
                      onSelected: (_) =>
                          setState(() => _selectedCategory = cat),
                    ),
                  );
                }),
                _buildAddCategoryChip(context, settings),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _submit,
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Add Task',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddCategoryChip(
      BuildContext context, SettingsProvider settings) {
    return ActionChip(
      avatar: const Icon(Icons.add, size: 16),
      label: const Text('New', style: TextStyle(fontSize: 13)),
      onPressed: () => _onAddCategory(context, settings),
    );
  }

  Future<void> _confirmDeleteCategory(
      BuildContext context, String category) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete "$category"?'),
        content: const Text(
            'Tasks in this category will be moved to General.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await context.read<TaskProvider>().moveCategory(category, 'General');
    if (!context.mounted) return;
    await context.read<SettingsProvider>().removeCategory(category);
    if (mounted && _selectedCategory == category) {
      setState(() => _selectedCategory = 'General');
    }
  }

  void _onAddCategory(BuildContext context, SettingsProvider settings) {
    final isPremium = PaywallHelper.isPremium(context);
    // Free tier is capped; 'General' is always free and not counted.
    final customCount = settings.categories.where((c) => c != 'General').length;
    if (!isPremium && customCount >= AppConstants.freeCategoryLimit) {
      PaywallHelper.showPaywallIfNeeded(context);
      return;
    }
    _showNewCategoryDialog(context, settings);
  }

  void _showNewCategoryDialog(
      BuildContext context, SettingsProvider settings) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Category'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'Category name'),
          onSubmitted: (_) => Navigator.pop(ctx, controller.text.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Add'),
          ),
        ],
      ),
    ).then((name) {
      if (name is String && name.isNotEmpty) {
        settings.addCategory(name);
        setState(() => _selectedCategory = name);
      }
    });
  }
}
