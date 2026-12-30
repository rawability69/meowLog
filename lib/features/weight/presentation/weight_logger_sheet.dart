// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawlog/core/database/app_database.dart';
import 'package:pawlog/features/weight/domain/weight_deviation.dart';
import 'package:pawlog/features/weight/providers/weight_providers.dart';

class WeightLoggerSheet extends ConsumerStatefulWidget {
  const WeightLoggerSheet({super.key, required this.pet});

  final Pet pet;

  static Future<WeightLogOutcome?> show(
    BuildContext context, {
    required Pet pet,
  }) {
    return showModalBottomSheet<WeightLogOutcome>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => WeightLoggerSheet(pet: pet),
    );
  }

  @override
  ConsumerState<WeightLoggerSheet> createState() => _WeightLoggerSheetState();
}

class _WeightLoggerSheetState extends ConsumerState<WeightLoggerSheet> {
  final _formKey = GlobalKey<FormState>();
  final _weightController = TextEditingController();
  final _notesController = TextEditingController();

  int? _bcsScore;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _weightController.addListener(_onWeightChanged);
  }

  @override
  void dispose() {
    _weightController.removeListener(_onWeightChanged);
    _weightController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _onWeightChanged() => setState(() {});

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    setState(() => _saving = true);

    final kg = double.parse(_weightController.text.trim());
    try {
      final outcome = await ref.read(weightActionsProvider).logWeight(
            petId: widget.pet.id,
            weightKg: kg,
            bcsScore: _bcsScore,
            notes: _notesController.text,
          );
      if (mounted) Navigator.of(context).pop(outcome);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final latestWeight = ref.watch(latestWeightForActivePetProvider);
    final parsedWeight = double.tryParse(_weightController.text.trim());
    final previewDeviation = parsedWeight != null && parsedWeight > 0
        ? WeightDeviationEvaluator.evaluate(
            currentWeightKg: parsedWeight,
            previousWeightKg: latestWeight?.weightKg,
          )
        : const WeightDeviationResult(hasAlert: false);

    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Log Weight & BCS — ${widget.pet.name}',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              if (latestWeight != null) ...[
                Text(
                  'Previous recorded weight: ${latestWeight.weightKg.toStringAsFixed(2)} kg',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
              ],
              TextFormField(
                key: const Key('weight_kg_field'),
                controller: _weightController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Weight (kg) *',
                  hintText: 'e.g., 14.2',
                ),
                validator: (v) {
                  final parsed = double.tryParse((v ?? '').trim());
                  if (parsed == null || parsed <= 0) {
                    return 'Enter a weight greater than 0 kg';
                  }
                  return null;
                },
              ),
              if (previewDeviation.hasAlert &&
                  previewDeviation.percentChange != null) ...[
                const SizedBox(height: 12),
                Card(
                  key: const Key('weight_deviation_alert_banner'),
                  color: theme.colorScheme.errorContainer,
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Icon(
                          Icons.trending_up,
                          color: theme.colorScheme.onErrorContainer,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Weight Alert: ${previewDeviation.percentChange! > 0 ? '+' : ''}${previewDeviation.percentChange!.toStringAsFixed(1)}% change (>10%) from previous weight. Consider consulting your vet.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onErrorContainer,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Body Condition Score (BCS 1–9, optional)',
                      style: theme.textTheme.labelLarge,
                    ),
                  ),
                  if (_bcsScore != null)
                    TextButton(
                      onPressed: () => setState(() => _bcsScore = null),
                      child: const Text('Clear'),
                    ),
                ],
              ),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (int score = 1; score <= 9; score++)
                    ChoiceChip(
                      key: Key('bcs_chip_$score'),
                      label: Text('$score'),
                      selected: _bcsScore == score,
                      onSelected: (_) => setState(() => _bcsScore = score),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('weight_notes_field'),
                controller: _notesController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                  hintText: 'e.g., After diet change or vet scale check',
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                key: const Key('save_weight_button'),
                onPressed: _saving ? null : _save,
                icon: const Icon(Icons.monitor_weight_outlined),
                label: const Text('Save Weight Log'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
