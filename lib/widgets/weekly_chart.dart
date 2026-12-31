import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../services/analytics_service.dart';

enum WeeklyChartMode { steps, calories }

/// Weekly bar chart powered by fl_chart. Shows one rod per weekday with the
/// step count (or calorie total) recorded that day.
class WeeklyChart extends StatelessWidget {
  const WeeklyChart({
    super.key,
    required this.stats,
    this.mode = WeeklyChartMode.steps,
    this.height = 240,
  });

  final WeeklyStats stats;
  final WeeklyChartMode mode;
  final double height;

  double _valueFor(DailyStat day) {
    return mode == WeeklyChartMode.steps
        ? day.steps.toDouble()
        : day.calories;
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color barColor = mode == WeeklyChartMode.steps
        ? theme.colorScheme.primary
        : theme.colorScheme.tertiary;

    double maxValue = 0;
    for (final DailyStat day in stats.days) {
      final double value = _valueFor(day);
      if (value > maxValue) {
        maxValue = value;
      }
    }

    return SizedBox(
      height: height,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: maxValue <= 0 ? 10 : maxValue * 1.2,
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipItem: (
                BarChartGroupData group,
                int groupIndex,
                BarChartRodData rod,
                int rodIndex,
              ) {
                final DailyStat day = stats.days[groupIndex];
                final String value = mode == WeeklyChartMode.steps
                    ? '${day.steps} steps'
                    : '${day.calories.toStringAsFixed(0)} kcal';
                return BarTooltipItem(
                  value,
                  TextStyle(
                    color: theme.colorScheme.onPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                );
              },
            ),
          ),
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            topTitles: const AxisTitles(),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 32,
                getTitlesWidget: (double value, TitleMeta meta) {
                  final int index = value.toInt();
                  if (index < 0 || index >= stats.days.length) {
                    return const SizedBox.shrink();
                  }
                  final DailyStat day = stats.days[index];
                  final String label = AnalyticsService.weekdayNames[index];
                  final bool isToday = _isToday(day.date);
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      label,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: isToday
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurfaceVariant,
                        fontWeight:
                            isToday ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          barGroups: <BarChartGroupData>[
            for (int index = 0; index < stats.days.length; index++)
              BarChartGroupData(
                x: index,
                barRods: <BarChartRodData>[
                  BarChartRodData(
                    toY: _valueFor(stats.days[index]),
                    width: 18,
                    borderRadius: BorderRadius.circular(6),
                    color: _isToday(stats.days[index].date)
                        ? theme.colorScheme.primary
                        : barColor.withValues(alpha: 0.55),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  bool _isToday(DateTime date) {
    final DateTime now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }
}

/// Formats a date range like "24 Nov - 30 Nov 2026".
String formatWeekRange(DateTime weekStart) {
  final DateTime end = weekStart.add(const Duration(days: 6));
  final DateFormat monthDay = DateFormat('d MMM');
  return '${monthDay.format(weekStart)} - ${DateFormat('d MMM yyyy').format(end)}';
}
