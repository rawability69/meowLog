// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:pawlog/core/database/app_database.dart';
import 'package:pawlog/features/pets/presentation/pet_form_screen.dart';
import 'package:pawlog/features/pets/presentation/pet_switcher_chip.dart';
import 'package:pawlog/features/pets/providers/pets_providers.dart';
import 'package:pawlog/features/symptoms/domain/emergency_keyword_detector.dart';
import 'package:pawlog/features/symptoms/domain/symptom_presets.dart';
import 'package:pawlog/features/symptoms/presentation/symptom_logger_sheet.dart';
import 'package:pawlog/features/timeline/domain/timeline_entry.dart';
import 'package:pawlog/features/timeline/providers/timeline_providers.dart';
import 'package:pawlog/features/weight/presentation/weight_logger_sheet.dart';

class TimelineScreen extends ConsumerWidget {
  const TimelineScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activePet = ref.watch(activePetProvider);
    final selectedFilter = ref.watch(timelineFilterProvider);
    final entries = ref.watch(filteredTimelineProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Timeline'),
        actions: const [
          PetSwitcherChip(),
        ],
      ),
      floatingActionButton: activePet == null
          ? null
          : FloatingActionButton.extended(
              key: const Key('log_symptom_fab'),
              heroTag: 'timeline_log_symptom_fab',
              onPressed: () => SymptomLoggerSheet.show(context, pet: activePet),
              icon: const Icon(Icons.healing),
              label: const Text('Log Symptom'),
            ),
      body: activePet == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.timeline,
                        size: 56, color: theme.colorScheme.primary),
                    const SizedBox(height: 12),
                    Text('Add a pet first', style: theme.textTheme.titleLarge),
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const PetFormScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.add),
                      label: const Text('Add Pet'),
                    ),
                  ],
                ),
              ),
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: FilledButton.tonalIcon(
                          key: const Key('quick_symptom_btn'),
                          onPressed: () =>
                              SymptomLoggerSheet.show(context, pet: activePet),
                          icon: const Icon(Icons.add_alert_outlined, size: 18),
                          label: const Text('Symptom'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          key: const Key('quick_weight_btn'),
                          onPressed: () =>
                              WeightLoggerSheet.show(context, pet: activePet),
                          icon: const Icon(Icons.monitor_weight_outlined,
                              size: 18),
                          label: const Text('Weight / BCS'),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: 52,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      for (final filter in TimelineFilter.values)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            key: Key('timeline_filter_${filter.name}'),
                            label: Text(filter.label),
                            selected: selectedFilter == filter,
                            onSelected: (_) {
                              ref
                                  .read(timelineFilterProvider.notifier)
                                  .select(filter);
                            },
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: entries.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(32),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.history,
                                  size: 52,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  selectedFilter == TimelineFilter.all
                                      ? 'No health logs yet for ${activePet.name}'
                                      : 'No ${selectedFilter.label.toLowerCase()} logs found',
                                  style: theme.textTheme.titleMedium,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Symptoms, medication actions, and weight entries will appear here in chronological order.',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                          itemCount: entries.length,
                          itemBuilder: (context, index) {
                            return _TimelineEntryCard(
                              entry: entries[index],
                              pet: activePet,
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}

class _TimelineEntryCard extends StatelessWidget {
  const _TimelineEntryCard({
    required this.entry,
    required this.pet,
  });

  final TimelineEntry entry;
  final Pet pet;

  @override
  Widget build(BuildContext context) {
    final timeStr =
        DateFormat('MMM d, HH:mm').format(entry.timestampUtc.toUtc());

    switch (entry.type) {
      case TimelineEntryType.symptom:
        return _buildSymptomCard(context, entry.symptom!, timeStr);
      case TimelineEntryType.medication:
        return _buildMedicationCard(context, entry.reminderLog!, timeStr);
      case TimelineEntryType.weight:
        return _buildWeightCard(context, entry.weightLog!, timeStr);
    }
  }

  Widget _buildSymptomCard(
    BuildContext context,
    SymptomLog symptom,
    String timeStr,
  ) {
    final theme = Theme.of(context);
    final matched = EmergencyKeywordDetector.detectMatches(
      symptomName: symptom.symptomName,
      notes: symptom.notes,
    );

    return Card(
      key: Key('timeline_symptom_${symptom.id}'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  symptom.isUrgent ? Icons.warning_amber : Icons.healing,
                  color: symptom.isUrgent
                      ? theme.colorScheme.error
                      : theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    symptom.symptomName,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  '$timeStr UTC',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                Chip(
                  label: Text(SymptomTemplateType.label(symptom.templateType)),
                  visualDensity: VisualDensity.compact,
                ),
                Chip(
                  label: Text('Severity ${symptom.severity}/5'),
                  visualDensity: VisualDensity.compact,
                ),
                Chip(
                  label: Text(SymptomTrend.label(symptom.trend)),
                  visualDensity: VisualDensity.compact,
                ),
                if (symptom.isRecurring)
                  const Chip(
                    label: Text('Recurring'),
                    visualDensity: VisualDensity.compact,
                  ),
                if (symptom.numericValue != null)
                  Chip(
                    label: Text(
                      '${symptom.numericValue} ${symptom.numericUnit ?? ''}'
                          .trim(),
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            if (symptom.notes != null && symptom.notes!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(symptom.notes!, style: theme.textTheme.bodyMedium),
            ],
            if (entry.attachments.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final att in entry.attachments)
                    Chip(
                      avatar: Icon(
                        att.mediaType == 'video' ? Icons.videocam : Icons.image,
                        size: 16,
                      ),
                      label: Text(p.basename(att.localFilePath)),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
            ],
            if (symptom.isUrgent) ...[
              const SizedBox(height: 10),
              EmergencyWarningBanner(
                matchedKeywords: matched,
                vetName: pet.vetName,
                vetPhone: pet.vetPhone,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMedicationCard(
    BuildContext context,
    ReminderLog log,
    String timeStr,
  ) {
    final theme = Theme.of(context);
    final medName = entry.medication?.name ?? 'Medication';
    final dosage = entry.medication?.dosage ?? '';

    final (icon, label) = switch (log.status) {
      'taken' => (Icons.check_circle, 'Taken'),
      'skipped' => (Icons.skip_next, 'Skipped'),
      'snoozed' => (Icons.snooze, 'Snoozed'),
      _ => (Icons.medication, log.status),
    };

    return Card(
      key: Key('timeline_med_${log.id}'),
      child: ListTile(
        leading: Icon(icon, color: theme.colorScheme.primary),
        title: Text('$medName — $label'),
        subtitle: Text(
          [
            if (dosage.isNotEmpty) dosage,
            if (log.note != null && log.note!.isNotEmpty) log.note!,
            '$timeStr UTC',
          ].join(' • '),
        ),
      ),
    );
  }

  Widget _buildWeightCard(
    BuildContext context,
    WeightLog weight,
    String timeStr,
  ) {
    final theme = Theme.of(context);
    final deviation = entry.weightDeviation;
    final hasAlert = deviation?.hasAlert ?? false;

    return Card(
      key: Key('timeline_weight_${weight.id}'),
      color: hasAlert
          ? theme.colorScheme.errorContainer.withValues(alpha: 0.45)
          : null,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.monitor_weight,
                  color: hasAlert
                      ? theme.colorScheme.error
                      : theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Weight: ${weight.weightKg.toStringAsFixed(2)} kg',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  '$timeStr UTC',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (weight.bcsScore != null)
                  Chip(
                    label: Text('BCS ${weight.bcsScore}/9'),
                    visualDensity: VisualDensity.compact,
                  ),
                if (deviation?.percentChange != null)
                  Chip(
                    avatar: hasAlert
                        ? Icon(Icons.warning_amber,
                            size: 16, color: theme.colorScheme.error)
                        : null,
                    label: Text(
                      '${deviation!.percentChange! > 0 ? '+' : ''}${deviation.percentChange!.toStringAsFixed(1)}%${hasAlert ? ' (>10% ALERT)' : ''}',
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            if (weight.notes != null && weight.notes!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(weight.notes!, style: theme.textTheme.bodyMedium),
            ],
          ],
        ),
      ),
    );
  }
}
