// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pawlog/features/medications/domain/adherence_calculator.dart';

class AdherenceHeatmapCard extends StatelessWidget {
  const AdherenceHeatmapCard({super.key, required this.summary});

  final AdherenceSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dateFmt = DateFormat.MMMd();

    return Card(
      key: const Key('adherence_heatmap_card'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.calendar_month, color: colors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '30-Day Adherence',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Chip(
                  key: const Key('adherence_streak_chip'),
                  avatar: const Icon(Icons.local_fire_department, size: 18),
                  label: Text('${summary.streakDays}d streak'),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  '${summary.adherencePercent.round()}%',
                  key: const Key('adherence_percent_text'),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    summary.totalScheduled == 0
                        ? 'No scheduled doses in the last 30 days'
                        : '${summary.totalTaken} of ${summary.totalScheduled} scheduled doses taken',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: summary.days.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 10,
                mainAxisSpacing: 6,
                crossAxisSpacing: 6,
              ),
              itemBuilder: (context, index) {
                final day = summary.days[index];
                final cellColor = _colorForStatus(day.status, colors);
                final tooltipText =
                    '${dateFmt.format(day.dateUtc)}: ${day.takenCount}/${day.scheduledCount} taken';

                return Tooltip(
                  message: tooltipText,
                  child: Container(
                    key: Key('heatmap_cell_$index'),
                    decoration: BoxDecoration(
                      color: cellColor,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: colors.outlineVariant.withValues(alpha: 0.5),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${day.dateUtc.day}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 10,
                        color: _textColorForStatus(day.status, colors),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                _LegendDot(
                  color: _colorForStatus(DayAdherenceStatus.allTaken, colors),
                  label: 'All taken',
                ),
                _LegendDot(
                  color: _colorForStatus(DayAdherenceStatus.partial, colors),
                  label: 'Partial',
                ),
                _LegendDot(
                  color: _colorForStatus(DayAdherenceStatus.missed, colors),
                  label: 'Missed',
                ),
                _LegendDot(
                  color: _colorForStatus(DayAdherenceStatus.noSchedule, colors),
                  label: 'No schedule',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static Color _colorForStatus(DayAdherenceStatus status, ColorScheme colors) {
    switch (status) {
      case DayAdherenceStatus.allTaken:
        return Colors.green.shade600;
      case DayAdherenceStatus.partial:
        return Colors.amber.shade600;
      case DayAdherenceStatus.missed:
        return colors.errorContainer;
      case DayAdherenceStatus.noSchedule:
        return colors.surfaceContainerHighest;
    }
  }

  static Color _textColorForStatus(
      DayAdherenceStatus status, ColorScheme colors) {
    switch (status) {
      case DayAdherenceStatus.allTaken:
        return Colors.white;
      case DayAdherenceStatus.partial:
        return Colors.black87;
      case DayAdherenceStatus.missed:
        return colors.onErrorContainer;
      case DayAdherenceStatus.noSchedule:
        return colors.onSurfaceVariant;
    }
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 4),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}
