import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/timer_provider.dart';
import '../config/theme.dart';
import '../models/pomodoro_session.dart';

class SessionTypeSelector extends StatelessWidget {
  const SessionTypeSelector({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<TimerProvider>(
      builder: (context, timer, child) {
        return Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildTab(context, timer, SessionType.work, 'Focus',
                  AppTheme.primaryColor),
              _buildTab(context, timer, SessionType.shortBreak, 'Short',
                  const Color(0xFF4CAF50)),
              _buildTab(context, timer, SessionType.longBreak, 'Long',
                  const Color(0xFF2196F3)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTab(
    BuildContext context,
    TimerProvider timer,
    SessionType type,
    String label,
    Color activeColor,
  ) {
    final isSelected = timer.sessionType == type;
    final isDisabled = timer.state != TimerState.idle;
    final screenWidth = MediaQuery.of(context).size.width;
    final hPadding = screenWidth * 0.05;
    final vPadding = screenWidth * 0.025;
    final fontSize = screenWidth * 0.035;

    return GestureDetector(
      onTap: isDisabled ? null : () => timer.setSessionType(type),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(horizontal: hPadding, vertical: vPadding),
        decoration: BoxDecoration(
          color: isSelected ? Theme.of(context).colorScheme.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
            color: isSelected ? activeColor : Colors.grey.shade500,
          ),
        ),
      ),
    );
  }
}
