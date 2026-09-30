import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../widgets/timer_display.dart';
import '../widgets/timer_controls.dart';
import '../widgets/session_type_selector.dart';
import '../providers/timer_provider.dart';
import '../providers/task_provider.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;
    final topPadding = screenHeight * 0.04;
    final bottomPadding = screenHeight * 0.06;

    return Scaffold(
      body: SafeArea(
        child: Consumer2<TimerProvider, TaskProvider>(
          builder: (context, timer, taskProvider, child) {
            return Column(
              children: [
                SizedBox(height: topPadding),
                const SessionTypeSelector(),
                SizedBox(height: screenHeight * 0.015),
                _buildActiveTaskChip(context, timer, taskProvider, screenWidth),
                const Spacer(),
                const TimerDisplay(),
                SizedBox(height: screenHeight * 0.02),
                _buildSessionDots(context, timer, screenWidth),
                const Spacer(),
                const TimerControls(),
                SizedBox(height: bottomPadding),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildActiveTaskChip(
    BuildContext context,
      TimerProvider timer, TaskProvider taskProvider, double screenWidth) {
    if (timer.activeTaskId == null) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.1),
        child: Text(
          'Long-press a task to link it here',
          style: TextStyle(fontSize: screenWidth * 0.032, color: Colors.grey.shade400),
          textAlign: TextAlign.center,
        ),
      );
    }

    final tasks = taskProvider.tasks;
    final activeTask = tasks.where((t) => t.id == timer.activeTaskId).toList();
    if (activeTask.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: screenWidth * 0.04,
        vertical: screenWidth * 0.02,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.task_alt, size: screenWidth * 0.04, color: Theme.of(context).colorScheme.primary),
          SizedBox(width: screenWidth * 0.02),
          Flexible(
            child: Text(
              activeTask.first.title,
              style: TextStyle(
                fontSize: screenWidth * 0.035,
                fontWeight: FontWeight.w500,
                color: Theme.of(context).colorScheme.primary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          SizedBox(width: screenWidth * 0.02),
          GestureDetector(
            onTap: () => timer.setActiveTask(null),
            child: Icon(Icons.close, size: screenWidth * 0.04, color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }

  Widget _buildSessionDots(BuildContext context, TimerProvider timer, double screenWidth) {
    final dotSize = screenWidth * 0.025;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(4, (index) {
        final isCompleted = index < timer.completedPomodoros % 4;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: dotSize,
          height: dotSize,
          margin: EdgeInsets.symmetric(horizontal: screenWidth * 0.01),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isCompleted ? Theme.of(context).colorScheme.primary : Colors.grey.shade300,
          ),
        );
      }),
    );
  }
}
