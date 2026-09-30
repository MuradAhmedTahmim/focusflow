import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/timer_provider.dart';
import '../models/pomodoro_session.dart';

class TimerControls extends StatelessWidget {
  const TimerControls({super.key});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Consumer<TimerProvider>(
      builder: (context, timer, child) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (timer.state != TimerState.idle)
              _buildButton(
                icon: Icons.stop_rounded,
                label: 'Reset',
                onPressed: timer.reset,
                color: Colors.grey.shade600,
                screenWidth: screenWidth,
              ),
            SizedBox(width: screenWidth * 0.06),
            _buildMainButton(context, timer, screenWidth),
            SizedBox(width: screenWidth * 0.06),
            if (timer.state == TimerState.idle)
              _buildButton(
                icon: Icons.skip_next_rounded,
                label: 'Skip',
                onPressed: () => _skipSession(context, timer),
                color: Colors.grey.shade600,
                screenWidth: screenWidth,
              ),
          ],
        );
      },
    );
  }

  Widget _buildMainButton(BuildContext context, TimerProvider timer, double screenWidth) {
    final isRunning = timer.state == TimerState.running;
    final icon = isRunning ? Icons.pause_rounded : Icons.play_arrow_rounded;
    final onPressed = isRunning ? timer.pause : timer.start;
    final buttonSize = screenWidth * 0.17;
    final iconSize = screenWidth * 0.085;

    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: buttonSize,
        height: buttonSize,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primary,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: iconSize),
      ),
    );
  }

  Widget _buildButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    required Color color,
    required double screenWidth,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          onPressed: onPressed,
          icon: Icon(icon, size: screenWidth * 0.07),
          color: color,
        ),
        Text(
          label,
          style: TextStyle(fontSize: screenWidth * 0.03, color: color),
        ),
      ],
    );
  }

  void _skipSession(BuildContext context, TimerProvider timer) {
    final nextType = timer.sessionType == SessionType.work
        ? SessionType.shortBreak
        : SessionType.work;
    timer.setSessionType(nextType);
  }
}
