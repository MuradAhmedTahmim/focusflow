import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../providers/stats_provider.dart';
import '../providers/subscription_provider.dart';
import '../utils/paywall_helper.dart';
import '../widgets/premium_badge.dart';
import '../widgets/streak_card.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Statistics'),
      ),
      body: Consumer2<StatsProvider, SubscriptionProvider>(
        builder: (context, stats, sub, _) {
          // Streak and summary cards are free; the weekly chart and session
          // history are FocusFlow Pro.
          if (!sub.isPremium) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StreakCard(
                    currentStreak: stats.currentStreak,
                    longestStreak: stats.longestStreak,
                  ),
                  const SizedBox(height: 24),
                  _buildSummaryCards(context, stats),
                  const SizedBox(height: 24),
                  _buildLockedInsights(context, stats),
                ],
              ),
            );
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StreakCard(
                  currentStreak: stats.currentStreak,
                  longestStreak: stats.longestStreak,
                ),
                const SizedBox(height: 24),
                _buildSummaryCards(context, stats),
                const SizedBox(height: 24),
                Text(
                  'This Week',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                _buildWeeklyChart(context, stats),
                const SizedBox(height: 24),
                Text(
                  'Recent Sessions',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                _buildRecentSessions(context, stats),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSummaryCards(BuildContext context, StatsProvider stats) {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            icon: Icons.timer,
            label: 'Today',
            value: '${stats.todayFocusMinutes}m',
            color: Colors.blue,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatCard(
            icon: Icons.check_circle_outline,
            label: 'Sessions',
            value: '${stats.totalSessions}',
            color: Colors.green,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatCard(
            icon: Icons.trending_up,
            label: 'Avg/Day',
            value: '${stats.averageDailyMinutes.round()}m',
            color: Colors.purple,
          ),
        ),
      ],
    );
  }

  /// Blurred preview of the weekly chart with an unlock prompt, shown to
  /// free users in place of the Pro insights.
  Widget _buildLockedInsights(BuildContext context, StatsProvider stats) {
    final theme = Theme.of(context);
    return Stack(
      alignment: Alignment.center,
      children: [
        ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
          child: IgnorePointer(child: _buildWeeklyChart(context, stats)),
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const PremiumBadge(size: 22),
            const SizedBox(height: 12),
            Text(
              'Weekly charts & session history',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => PaywallHelper.showPaywallIfNeeded(context),
              child: const Text('Unlock with Pro'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildWeeklyChart(BuildContext context, StatsProvider stats) {
    final weeklyData = stats.weeklyMinutes;
    final maxMinutes = weeklyData.reduce((a, b) => a > b ? a : b);
    final maxY = maxMinutes > 0 ? (maxMinutes + 20).toDouble() : 60.0;
    final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final theme = Theme.of(context);

    return Container(
      height: 200,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? theme.cardColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: BarChart(
        BarChartData(
          maxY: maxY,
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                return BarTooltipItem(
                  '${rod.toY.round()}m',
                  TextStyle(color: theme.colorScheme.onSurface, fontSize: 12),
                );
              },
            ),
          ),
          titlesData: FlTitlesData(
            show: true,
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      days[value.toInt()],
                      style: TextStyle(
                        fontSize: 11,
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  );
                },
              ),
            ),
            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          borderData: FlBorderData(show: false),
          gridData: const FlGridData(show: false),
          barGroups: List.generate(7, (i) {
            return BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: weeklyData[i].toDouble(),
                  color: theme.colorScheme.primary,
                  width: 24,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }

  Widget _buildRecentSessions(BuildContext context, StatsProvider stats) {
    final theme = Theme.of(context);
    final recentWork = stats.sessions
        .where((s) => s.type == SessionType.work)
        .take(10)
        .toList();

    if (recentWork.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            'Complete a focus session to see your history',
            style: TextStyle(color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
          ),
        ),
      );
    }

    return Column(
      children: recentWork.map((session) {
        final minutes = session.durationSeconds ~/ 60;
        final time = _formatTime(session.completedAt);
        return ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.check, color: theme.colorScheme.primary, size: 20),
          ),
          title: Text('${minutes}min focus session'),
          subtitle: Text(time),
        );
      }).toList(),
    );
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays == 1) return 'Yesterday';
    return '${dt.day}/${dt.month}';
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? theme.cardColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 8),
          Text(
            value,
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }
}
