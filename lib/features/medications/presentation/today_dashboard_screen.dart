// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pawlog/core/database/app_database.dart';
import 'package:pawlog/features/medications/domain/medication_logic.dart';
import 'package:pawlog/features/medications/domain/schedule_config.dart';
import 'package:pawlog/features/medications/domain/today_dose_item.dart';
import 'package:pawlog/features/medications/presentation/adherence_heatmap_card.dart';
import 'package:pawlog/features/medications/presentation/medication_form_screen.dart';
import 'package:pawlog/features/medications/providers/medications_providers.dart';
import 'package:pawlog/features/pets/presentation/pet_form_screen.dart';
import 'package:pawlog/features/pets/presentation/pet_switcher_chip.dart';
import 'package:pawlog/features/pets/providers/pets_providers.dart';

class TodayDashboardScreen extends ConsumerWidget {
  const TodayDashboardScreen({super.key});

  Future<void> _handleTaken(
    BuildContext context,
    WidgetRef ref,
    TodayDoseItem item,
  ) async {
    final actions = ref.read(medicationActionsProvider);
    final recentTaken = await actions.checkDoubleDoseRisk(item.medication);

    if (recentTaken != null && context.mounted) {
      final elapsed = ref
          .read(clockProvider)()
          .toUtc()
          .difference(recentTaken.actionAtUtc.toUtc())
          .inMinutes;
      final proceed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          key: const Key('double_dose_warning_dialog'),
          icon: Icon(
            Icons.warning_amber_rounded,
            color: Theme.of(dialogContext).colorScheme.error,
            size: 32,
          ),
          title: const Text('Double-Dose Warning'),
          content: Text(
            '${item.medication.name} was already marked Taken $elapsed minutes ago '
            '(minimum safe gap is ${item.medication.minDoseGapMinutes} min). '
            'Are you sure you want to log another dose?',
          ),
          actions: [
            TextButton(
              key: const Key('double_dose_cancel_btn'),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              key: const Key('double_dose_confirm_btn'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Log Anyway'),
            ),
          ],
        ),
      );
      if (proceed != true) return;
    }

    await actions.logDose(
      medication: item.medication,
      scheduledAtUtc: item.scheduledAtUtc,
      status: 'taken',
    );
  }

  Future<void> _handleSkipped(
    BuildContext context,
    WidgetRef ref,
    TodayDoseItem item,
  ) async {
    final result = await showDialog<String?>(
      context: context,
      builder: (_) => _SkipReasonDialog(medicationName: item.medication.name),
    );

    if (result != null) {
      await ref.read(medicationActionsProvider).logDose(
            medication: item.medication,
            scheduledAtUtc: item.scheduledAtUtc,
            status: 'skipped',
            note: result,
          );
    }
  }

  Future<void> _handleSnoozed(
    BuildContext context,
    WidgetRef ref,
    TodayDoseItem item,
  ) async {
    if (!item.medication.allowSnooze) return;
    await ref.read(medicationActionsProvider).logDose(
          medication: item.medication,
          scheduledAtUtc: item.scheduledAtUtc,
          status: 'snoozed',
          note: 'Snoozed +15m',
        );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${item.medication.name} snoozed for 15 minutes'),
        ),
      );
    }
  }

  Future<void> _confirmDeleteMed(
    BuildContext context,
    WidgetRef ref,
    Medication med,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Delete ${med.name}?'),
        content: const Text(
          'This will permanently delete this medication and its reminder logs.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(medicationActionsProvider).deleteMedication(med.id);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activePet = ref.watch(activePetProvider);
    final meds =
        ref.watch(activePetMedicationsProvider).asData?.value ?? const [];
    final todayItems = ref.watch(todayDoseItemsProvider);
    final adherence = ref.watch(adherenceSummaryProvider);
    final theme = Theme.of(context);

    final lowStockMeds = meds.where((m) {
      return m.isActive &&
          MedicationLogic.isLowStock(
            stockRemaining: m.stockRemaining,
            lowStockThreshold: m.lowStockThreshold,
          );
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Today'),
        actions: const [
          PetSwitcherChip(),
        ],
      ),
      floatingActionButton: activePet == null
          ? null
          : FloatingActionButton.extended(
              key: const Key('add_med_fab'),
              heroTag: 'today_add_med_fab',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => MedicationFormScreen(petId: activePet.id),
                  ),
                );
              },
              icon: const Icon(Icons.medication),
              label: const Text('Add Med'),
            ),
      body: activePet == null
          ? _NoPetEmptyState(
              onAddPet: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const PetFormScreen(),
                  ),
                );
              },
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                if (lowStockMeds.isNotEmpty) ...[
                  Card(
                    key: const Key('low_stock_banner'),
                    color: theme.colorScheme.errorContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.inventory_2_outlined,
                            color: theme.colorScheme.onErrorContainer,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Low Stock Alert',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    color: theme.colorScheme.onErrorContainer,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                for (final m in lowStockMeds)
                                  Text(
                                    _lowStockLine(m),
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onErrorContainer,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                Text(
                  'Today\'s Schedule',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                if (todayItems.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Icon(
                            Icons.check_circle_outline,
                            size: 40,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            meds.isEmpty
                                ? 'No medications yet for ${activePet.name}'
                                : 'No doses scheduled for today',
                            style: theme.textTheme.titleSmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            meds.isEmpty
                                ? 'Tap "Add Med" to set up a daily, interval, or as-needed schedule.'
                                : 'You can still manage or edit all medications below.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  for (int i = 0; i < todayItems.length; i++)
                    _TodayDoseCard(
                      item: todayItems[i],
                      index: i,
                      onTaken: () => _handleTaken(context, ref, todayItems[i]),
                      onSkipped: () =>
                          _handleSkipped(context, ref, todayItems[i]),
                      onSnoozed: () =>
                          _handleSnoozed(context, ref, todayItems[i]),
                    ),
                const SizedBox(height: 16),
                AdherenceHeatmapCard(summary: adherence),
                if (meds.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    'All Medications (${meds.length})',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  for (final med in meds)
                    Card(
                      child: ListTile(
                        leading: Icon(
                          Icons.medication_liquid,
                          color: med.isActive
                              ? theme.colorScheme.primary
                              : theme.colorScheme.outline,
                        ),
                        title: Text(
                          med.name,
                          style: TextStyle(
                            decoration: med.isActive
                                ? null
                                : TextDecoration.lineThrough,
                          ),
                        ),
                        subtitle: Text(_medicationSubtitle(med)),
                        trailing: PopupMenuButton<String>(
                          onSelected: (action) {
                            if (action == 'edit') {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => MedicationFormScreen(
                                    petId: activePet.id,
                                    existingMedication: med,
                                  ),
                                ),
                              );
                            } else if (action == 'delete') {
                              _confirmDeleteMed(context, ref, med);
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'edit', child: Text('Edit')),
                            PopupMenuItem(
                                value: 'delete', child: Text('Delete')),
                          ],
                        ),
                      ),
                    ),
                ],
              ],
            ),
    );
  }

  static String _lowStockLine(Medication med) {
    final days = MedicationLogic.estimatedDaysRemaining(
      stockRemaining: med.stockRemaining,
      scheduleType: med.scheduleType,
      scheduleConfigJson: med.scheduleConfigJson,
    );
    final daysStr =
        days == null ? '' : ' (~${days.toStringAsFixed(1)} days left)';
    return '${med.name}: ${med.stockRemaining} doses left$daysStr';
  }

  static String _medicationSubtitle(Medication med) {
    final parts = <String>[
      med.dosage,
      ScheduleType.label(med.scheduleType),
      if (!med.isActive) 'Paused',
    ];
    if (med.stockRemaining != null) {
      final days = MedicationLogic.estimatedDaysRemaining(
        stockRemaining: med.stockRemaining,
        scheduleType: med.scheduleType,
        scheduleConfigJson: med.scheduleConfigJson,
      );
      if (days != null) {
        parts.add(
            '${med.stockRemaining} left (~${days.toStringAsFixed(1)}d)');
      } else {
        parts.add('${med.stockRemaining} left');
      }
    }
    return parts.join(' • ');
  }
}

class _TodayDoseCard extends StatelessWidget {
  const _TodayDoseCard({
    required this.item,
    required this.index,
    required this.onTaken,
    required this.onSkipped,
    required this.onSnoozed,
  });

  final TodayDoseItem item;
  final int index;
  final VoidCallback onTaken;
  final VoidCallback onSkipped;
  final VoidCallback onSnoozed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final med = item.medication;
    final timeStr = item.isAsNeeded
        ? 'As Needed'
        : '${DateFormat.Hm().format(item.scheduledAtUtc.toUtc())} UTC';

    final statusColor = switch (item.latestLog?.status) {
      'taken' => Colors.green.shade700,
      'skipped' => theme.colorScheme.secondary,
      'snoozed' => Colors.amber.shade800,
      _ => theme.colorScheme.primary,
    };

    return Card(
      key: Key('today_dose_card_${med.id}_$index'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        med.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${med.dosage} • $timeStr',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    item.statusLabel,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: statusColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            if (med.stockRemaining != null) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        item.isLowStock
                            ? Icons.warning_amber_rounded
                            : Icons.inventory_2_outlined,
                        size: 16,
                        color: item.isLowStock
                            ? theme.colorScheme.error
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        item.estimatedDaysRemaining != null
                            ? 'Stock: ${med.stockRemaining} (~${item.estimatedDaysRemaining!.toStringAsFixed(1)} days)'
                            : 'Stock: ${med.stockRemaining} doses',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: item.isLowStock
                              ? theme.colorScheme.error
                              : theme.colorScheme.onSurfaceVariant,
                          fontWeight:
                              item.isLowStock ? FontWeight.bold : null,
                        ),
                      ),
                    ],
                  ),
                  if (item.isLowStock)
                    Text(
                      'LOW STOCK',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.error,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                ],
              ),
            ],
            if (item.latestLog?.note != null &&
                item.latestLog!.note!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                'Note: ${item.latestLog!.note}',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontStyle: FontStyle.italic,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  key: Key('dose_taken_btn_${med.id}_$index'),
                  onPressed: onTaken,
                  icon: const Icon(Icons.check, size: 18),
                  label: const Text('Taken'),
                ),
                OutlinedButton.icon(
                  key: Key('dose_skipped_btn_${med.id}_$index'),
                  onPressed: onSkipped,
                  icon: const Icon(Icons.skip_next, size: 18),
                  label: const Text('Skipped'),
                ),
                Tooltip(
                  message: med.allowSnooze
                      ? 'Snooze reminder by 15 minutes'
                      : 'Snooze disabled for this medication',
                  child: OutlinedButton.icon(
                    key: Key('dose_snoozed_btn_${med.id}_$index'),
                    onPressed: med.allowSnooze ? onSnoozed : null,
                    icon: const Icon(Icons.snooze, size: 18),
                    label: const Text('Snooze +15m'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _NoPetEmptyState extends StatelessWidget {
  const _NoPetEmptyState({required this.onAddPet});

  final VoidCallback onAddPet;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.pets, size: 64, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text(
              'Welcome to PawLog',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Add your first pet to start tracking daily medications, '
              'illnesses, weight, and offline ER cards.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              key: const Key('welcome_add_pet_btn'),
              onPressed: onAddPet,
              icon: const Icon(Icons.add),
              label: const Text('Add Your First Pet'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SkipReasonDialog extends StatefulWidget {
  const _SkipReasonDialog({required this.medicationName});

  final String medicationName;

  @override
  State<_SkipReasonDialog> createState() => _SkipReasonDialogState();
}

class _SkipReasonDialogState extends State<_SkipReasonDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      key: const Key('skip_reason_dialog'),
      title: Text('Skip ${widget.medicationName}?'),
      content: TextField(
        key: const Key('skip_reason_field'),
        controller: _controller,
        decoration: const InputDecoration(
          labelText: 'Reason (optional)',
          hintText: 'e.g., Vomited, vet advised hold',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('skip_confirm_btn'),
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: const Text('Skip Dose'),
        ),
      ],
    );
  }
}
