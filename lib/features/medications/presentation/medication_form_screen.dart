// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pawlog/core/database/app_database.dart';
import 'package:pawlog/features/medications/domain/schedule_config.dart';
import 'package:pawlog/features/medications/providers/medications_providers.dart';

class MedicationFormScreen extends ConsumerStatefulWidget {
  const MedicationFormScreen({
    super.key,
    required this.petId,
    this.existingMedication,
  });

  final String petId;
  final Medication? existingMedication;

  @override
  ConsumerState<MedicationFormScreen> createState() =>
      _MedicationFormScreenState();
}

class _MedicationFormScreenState extends ConsumerState<MedicationFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _dosageController;
  late final TextEditingController _intervalHoursController;
  late final TextEditingController _stockController;
  late final TextEditingController _lowStockController;
  late final TextEditingController _minGapController;
  late final TextEditingController _notesController;

  late String _scheduleType;
  late List<String> _times;
  late Set<int> _weekdays;
  late DateTime _startDateUtc;
  DateTime? _endDateUtc;
  late bool _allowSnooze;
  late bool _isActive;
  bool _saving = false;

  static const _weekdayLabels = <int, String>{
    DateTime.monday: 'Mon',
    DateTime.tuesday: 'Tue',
    DateTime.wednesday: 'Wed',
    DateTime.thursday: 'Thu',
    DateTime.friday: 'Fri',
    DateTime.saturday: 'Sat',
    DateTime.sunday: 'Sun',
  };

  @override
  void initState() {
    super.initState();
    final med = widget.existingMedication;
    final config = med != null
        ? ScheduleConfig.fromJsonString(med.scheduleConfigJson)
        : const ScheduleConfig();

    _nameController = TextEditingController(text: med?.name ?? '');
    _dosageController = TextEditingController(text: med?.dosage ?? '');
    _intervalHoursController =
        TextEditingController(text: config.intervalHours.toString());
    _stockController = TextEditingController(
      text: med?.stockRemaining != null ? med!.stockRemaining!.toString() : '',
    );
    _lowStockController = TextEditingController(
      text: med?.lowStockThreshold != null
          ? med!.lowStockThreshold!.toString()
          : '',
    );
    _minGapController = TextEditingController(
      text: (med?.minDoseGapMinutes ?? 120).toString(),
    );
    _notesController = TextEditingController(text: med?.notes ?? '');

    _scheduleType = med?.scheduleType ?? ScheduleType.daily;
    _times = List<String>.from(config.times);
    _weekdays = Set<int>.from(config.weekdays);
    final nowUtc = ref.read(clockProvider)().toUtc();
    _startDateUtc = med?.startDateUtc.toUtc() ??
        DateTime.utc(nowUtc.year, nowUtc.month, nowUtc.day, 8);
    _endDateUtc = med?.endDateUtc?.toUtc();
    _allowSnooze = med?.allowSnooze ?? true;
    _isActive = med?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _dosageController.dispose();
    _intervalHoursController.dispose();
    _stockController.dispose();
    _lowStockController.dispose();
    _minGapController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _addTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 8, minute: 0),
    );
    if (picked == null) return;
    final formatted =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    if (!_times.contains(formatted)) {
      setState(() {
        _times.add(formatted);
        _times.sort();
      });
    }
  }

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDateUtc.toLocal(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _startDateUtc = DateTime.utc(
          picked.year,
          picked.month,
          picked.day,
          _startDateUtc.hour,
          _startDateUtc.minute,
        );
      });
    }
  }

  Future<void> _pickEndDate() async {
    final initial = _endDateUtc?.toLocal() ??
        _startDateUtc.toLocal().add(const Duration(days: 10));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(_startDateUtc.toLocal())
          ? _startDateUtc.toLocal()
          : initial,
      firstDate: _startDateUtc.toLocal(),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _endDateUtc =
            DateTime.utc(picked.year, picked.month, picked.day, 23, 59);
      });
    }
  }

  void _setCourseDays(int? days) {
    setState(() {
      if (days == null) {
        _endDateUtc = null;
      } else {
        final end = _startDateUtc.add(Duration(days: days - 1));
        _endDateUtc = DateTime.utc(end.year, end.month, end.day, 23, 59);
      }
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    if (_scheduleType == ScheduleType.weekly && _weekdays.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select at least one weekday.')),
      );
      return;
    }

    setState(() => _saving = true);

    final intervalHours =
        int.tryParse(_intervalHoursController.text.trim()) ?? 8;
    final stockText = _stockController.text.trim();
    final stock = stockText.isEmpty ? null : int.tryParse(stockText);
    final lowStockText = _lowStockController.text.trim();
    final lowStock = lowStockText.isEmpty ? null : int.tryParse(lowStockText);
    final minGap = int.tryParse(_minGapController.text.trim()) ?? 120;

    final config = ScheduleConfig(
      times: _times.isEmpty ? const ['08:00'] : _times,
      intervalHours: intervalHours > 0 ? intervalHours : 8,
      weekdays: (_weekdays.toList()..sort()),
    );

    final actions = ref.read(medicationActionsProvider);
    try {
      if (widget.existingMedication == null) {
        await actions.createMedication(
          petId: widget.petId,
          name: _nameController.text,
          dosage: _dosageController.text,
          scheduleType: _scheduleType,
          scheduleConfig: config,
          startDateUtc: _startDateUtc,
          endDateUtc: _endDateUtc,
          stockRemaining: stock,
          lowStockThreshold: lowStock,
          minDoseGapMinutes: minGap,
          allowSnooze: _allowSnooze,
          isActive: _isActive,
          notes: _notesController.text,
        );
      } else {
        await actions.updateMedication(
          id: widget.existingMedication!.id,
          name: _nameController.text,
          dosage: _dosageController.text,
          scheduleType: _scheduleType,
          scheduleConfig: config,
          startDateUtc: _startDateUtc,
          endDateUtc: _endDateUtc,
          stockRemaining: stock,
          lowStockThreshold: lowStock,
          minDoseGapMinutes: minGap,
          allowSnooze: _allowSnooze,
          isActive: _isActive,
          notes: _notesController.text,
        );
      }
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existingMedication != null;
    final dateFmt = DateFormat.yMMMd();
    final theme = Theme.of(context);

    final usesTimes = _scheduleType == ScheduleType.daily ||
        _scheduleType == ScheduleType.everyOtherDay ||
        _scheduleType == ScheduleType.weekly;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Edit Medication' : 'Add Medication'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              key: const Key('med_name_field'),
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Medication Name *',
                hintText: 'e.g., Keppra, Insulin, Apoquel',
              ),
              textCapitalization: TextCapitalization.words,
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Enter medication name' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('med_dosage_field'),
              controller: _dosageController,
              decoration: const InputDecoration(
                labelText: 'Dosage *',
                hintText: 'e.g., 250 mg (1 tablet)',
              ),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Enter dosage' : null,
            ),
            const SizedBox(height: 16),
            Text('Schedule Type', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              key: const Key('med_schedule_type_dropdown'),
              initialValue: _scheduleType,
              decoration: const InputDecoration(labelText: 'Frequency'),
              items: [
                for (final type in ScheduleType.all)
                  DropdownMenuItem(
                    value: type,
                    child: Text(ScheduleType.label(type)),
                  ),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _scheduleType = value);
              },
            ),
            const SizedBox(height: 12),
            if (_scheduleType == ScheduleType.daily) ...[
              Wrap(
                spacing: 8,
                children: [
                  ActionChip(
                    label: const Text('1x Daily'),
                    onPressed: () => setState(() => _times = ['08:00']),
                  ),
                  ActionChip(
                    label: const Text('2x Daily'),
                    onPressed: () =>
                        setState(() => _times = ['08:00', '20:00']),
                  ),
                  ActionChip(
                    label: const Text('3x Daily'),
                    onPressed: () =>
                        setState(() => _times = ['08:00', '14:00', '20:00']),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
            if (usesTimes) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Scheduled Times (UTC)',
                      style: theme.textTheme.bodyMedium),
                  TextButton.icon(
                    onPressed: _addTime,
                    icon: const Icon(Icons.add_alarm),
                    label: const Text('Add Time'),
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final time in _times)
                    InputChip(
                      label: Text(time),
                      onDeleted: _times.length > 1
                          ? () => setState(() => _times.remove(time))
                          : null,
                    ),
                ],
              ),
              const SizedBox(height: 12),
            ],
            if (_scheduleType == ScheduleType.intervalHours) ...[
              TextFormField(
                key: const Key('med_interval_hours_field'),
                controller: _intervalHoursController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Interval (hours) *',
                  hintText: 'e.g., 8 for every 8 hours',
                ),
                validator: (v) {
                  if (_scheduleType != ScheduleType.intervalHours) return null;
                  final n = int.tryParse((v ?? '').trim());
                  if (n == null || n < 1 || n > 24) {
                    return 'Enter hours between 1 and 24';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final h in const [4, 6, 8, 12])
                    ActionChip(
                      label: Text('Every ${h}h'),
                      onPressed: () => setState(
                        () => _intervalHoursController.text = '$h',
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
            ],
            if (_scheduleType == ScheduleType.weekly) ...[
              Text('Days of Week', style: theme.textTheme.bodyMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final entry in _weekdayLabels.entries)
                    FilterChip(
                      label: Text(entry.value),
                      selected: _weekdays.contains(entry.key),
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            _weekdays.add(entry.key);
                          } else {
                            _weekdays.remove(entry.key);
                          }
                        });
                      },
                    ),
                ],
              ),
              const SizedBox(height: 12),
            ],
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickStartDate,
                    icon: const Icon(Icons.calendar_today),
                    label: Text('Start: ${dateFmt.format(_startDateUtc.toLocal())}'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickEndDate,
                    icon: const Icon(Icons.event),
                    label: Text(
                      _endDateUtc == null
                          ? 'End: Ongoing'
                          : 'End: ${dateFmt.format(_endDateUtc!.toLocal())}',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Ongoing'),
                  selected: _endDateUtc == null,
                  onSelected: (_) => _setCourseDays(null),
                ),
                for (final d in const [7, 10, 14])
                  ActionChip(
                    label: Text('$d-day course'),
                    onPressed: () => _setCourseDays(d),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Inventory & Refill Tracking',
                style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    key: const Key('med_stock_field'),
                    controller: _stockController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Stock (doses)',
                      hintText: 'e.g., 30',
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return null;
                      final n = int.tryParse(v.trim());
                      if (n == null || n < 0) return 'Enter >= 0';
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    key: const Key('med_low_stock_field'),
                    controller: _lowStockController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Low-Stock Alert',
                      hintText: 'e.g., 5',
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return null;
                      final n = int.tryParse(v.trim());
                      if (n == null || n < 0) return 'Enter >= 0';
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Safety & Reminders', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            TextFormField(
              key: const Key('med_min_gap_field'),
              controller: _minGapController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Min Dose Gap (minutes)',
                helperText: 'Shows double-dose confirmation if taken within this window',
              ),
              validator: (v) {
                final n = int.tryParse((v ?? '').trim());
                if (n == null || n < 0) return 'Enter >= 0 minutes';
                return null;
              },
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              key: const Key('med_allow_snooze_switch'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Allow Snooze (+15m)'),
              subtitle: const Text('Disable for strict time-critical medications'),
              value: _allowSnooze,
              onChanged: (v) => setState(() => _allowSnooze = v),
            ),
            SwitchListTile(
              key: const Key('med_is_active_switch'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Active Medication'),
              subtitle: const Text('Inactive meds are paused and hidden from ER QR card'),
              value: _isActive,
              onChanged: (v) => setState(() => _isActive = v),
            ),
            const SizedBox(height: 8),
            TextFormField(
              key: const Key('med_notes_field'),
              controller: _notesController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Instructions / Notes',
                hintText: 'e.g., Give with food',
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              key: const Key('save_med_button'),
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.save),
              label: Text(isEdit ? 'Save Medication' : 'Add Medication'),
            ),
          ],
        ),
      ),
    );
  }
}
