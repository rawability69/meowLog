// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:pawlog/core/database/app_database.dart';
import 'package:pawlog/features/medications/providers/medications_providers.dart';
import 'package:pawlog/features/symptoms/domain/emergency_keyword_detector.dart';
import 'package:pawlog/features/symptoms/domain/media_picker_service.dart';
import 'package:pawlog/features/symptoms/domain/symptom_presets.dart';
import 'package:pawlog/features/symptoms/providers/symptoms_providers.dart';

class SymptomLoggerSheet extends ConsumerStatefulWidget {
  const SymptomLoggerSheet({super.key, required this.pet});

  final Pet pet;

  static Future<bool?> show(BuildContext context, {required Pet pet}) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => SymptomLoggerSheet(pet: pet),
    );
  }

  @override
  ConsumerState<SymptomLoggerSheet> createState() => _SymptomLoggerSheetState();
}

class _SymptomLoggerSheetState extends ConsumerState<SymptomLoggerSheet> {
  final _formKey = GlobalKey<FormState>();
  final _symptomController = TextEditingController();
  final _numericController = TextEditingController();
  final _notesController = TextEditingController();

  String _templateType = SymptomTemplateType.general;
  int _severity = 3;
  String _trend = SymptomTrend.unchanged;
  bool _isRecurring = false;
  bool _manualUrgent = false;
  String? _numericUnit;
  DateTime? _endedAtUtc;
  final List<PickedMedia> _attachments = [];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _symptomController.addListener(_onTextChanged);
    _notesController.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _symptomController.removeListener(_onTextChanged);
    _notesController.removeListener(_onTextChanged);
    _symptomController.dispose();
    _numericController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    setState(() {});
  }

  void _selectTemplate(String type) {
    setState(() {
      _templateType = type;
      _numericUnit = SymptomTemplateType.defaultNumericUnit(type);
    });
  }

  Future<void> _pickEndTime() async {
    final nowLocal = DateTime.now();
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(nowLocal),
    );
    if (picked == null) return;
    final endedLocal = DateTime(
      nowLocal.year,
      nowLocal.month,
      nowLocal.day,
      picked.hour,
      picked.minute,
    );
    setState(() => _endedAtUtc = endedLocal.toUtc());
  }

  Future<void> _pickMedia({required bool isVideo}) async {
    final picker = ref.read(mediaPickerServiceProvider);
    final media = isVideo ? await picker.pickVideo() : await picker.pickImage();
    if (media != null && mounted) {
      setState(() => _attachments.add(media));
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    setState(() => _saving = true);

    final numericText = _numericController.text.trim();
    final numericVal =
        numericText.isEmpty ? null : double.tryParse(numericText);
    final nowUtc = ref.read(clockProvider)().toUtc();

    try {
      await ref.read(symptomActionsProvider).logSymptom(
            petId: widget.pet.id,
            templateType: _templateType,
            symptomName: _symptomController.text,
            severity: _severity,
            trend: _trend,
            isRecurring: _isRecurring,
            manualUrgent: _manualUrgent,
            numericValue: numericVal,
            numericUnit: numericVal == null ? null : _numericUnit,
            occurredAtUtc: nowUtc,
            endedAtUtc: _endedAtUtc,
            notes: _notesController.text,
            attachments: List<PickedMedia>.unmodifiable(_attachments),
          );
      if (mounted) Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final matchedKeywords = EmergencyKeywordDetector.detectMatches(
      symptomName: _symptomController.text,
      notes: _notesController.text,
    );
    final isUrgentDetected = matchedKeywords.isNotEmpty;
    final quickOptions = SymptomTemplateType.quickSymptoms(_templateType);
    final numericLabel = SymptomTemplateType.numericFieldLabel(_templateType);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.88,
        minChildSize: 0.5,
        maxChildSize: 0.96,
        builder: (context, scrollController) => Form(
          key: _formKey,
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Log Symptom — ${widget.pet.name}',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final type in SymptomTemplateType.all)
                    ChoiceChip(
                      key: Key('preset_chip_$type'),
                      label: Text(SymptomTemplateType.label(type)),
                      selected: _templateType == type,
                      onSelected: (_) => _selectTemplate(type),
                    ),
                ],
              ),
              if (isUrgentDetected) ...[
                const SizedBox(height: 12),
                EmergencyWarningBanner(
                  key: const Key('symptom_emergency_banner'),
                  matchedKeywords: matchedKeywords,
                  vetName: widget.pet.vetName,
                  vetPhone: widget.pet.vetPhone,
                ),
              ],
              const SizedBox(height: 12),
              Text('Quick Select', style: theme.textTheme.labelLarge),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final option in quickOptions)
                    ActionChip(
                      key: Key('quick_symptom_$option'),
                      label: Text(option),
                      onPressed: () {
                        _symptomController.text = option;
                      },
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('symptom_name_field'),
                controller: _symptomController,
                decoration: const InputDecoration(
                  labelText: 'Symptom *',
                  hintText: 'e.g., Seizure, Vomiting, Lethargy',
                ),
                validator: (v) => v == null || v.trim().isEmpty
                    ? 'Enter a symptom name'
                    : null,
              ),
              if (numericLabel != null) ...[
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        key: const Key('symptom_numeric_field'),
                        controller: _numericController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: numericLabel,
                          suffixText: _templateType == SymptomTemplateType.epilepsy
                              ? 'sec'
                              : _numericUnit,
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return null;
                          final parsed = double.tryParse(v.trim());
                          if (parsed == null || parsed < 0) {
                            return 'Enter a valid number';
                          }
                          return null;
                        },
                      ),
                    ),
                    if (_templateType == SymptomTemplateType.diabetes) ...[
                      const SizedBox(width: 8),
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(value: 'mg/dL', label: Text('mg/dL')),
                          ButtonSegment(value: 'mmol/L', label: Text('mmol/L')),
                        ],
                        selected: {_numericUnit ?? 'mg/dL'},
                        onSelectionChanged: (sel) {
                          setState(() => _numericUnit = sel.first);
                        },
                      ),
                    ],
                  ],
                ),
              ],
              const SizedBox(height: 14),
              Text('Severity (1 Mild – 5 Severe)',
                  style: theme.textTheme.labelLarge),
              const SizedBox(height: 6),
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 1, label: Text('1')),
                  ButtonSegment(value: 2, label: Text('2')),
                  ButtonSegment(value: 3, label: Text('3')),
                  ButtonSegment(value: 4, label: Text('4')),
                  ButtonSegment(value: 5, label: Text('5')),
                ],
                selected: {_severity},
                onSelectionChanged: (sel) =>
                    setState(() => _severity = sel.first),
              ),
              const SizedBox(height: 14),
              Text('Trend', style: theme.textTheme.labelLarge),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final t in SymptomTrend.all)
                    ChoiceChip(
                      label: Text(SymptomTrend.label(t)),
                      selected: _trend == t,
                      onSelected: (_) => setState(() => _trend = t),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                key: const Key('symptom_recurring_switch'),
                contentPadding: EdgeInsets.zero,
                title: const Text('Recurring symptom'),
                value: _isRecurring,
                onChanged: (v) => setState(() => _isRecurring = v),
              ),
              if (!isUrgentDetected)
                SwitchListTile(
                  key: const Key('symptom_urgent_switch'),
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Mark as Urgent'),
                  value: _manualUrgent,
                  onChanged: (v) => setState(() => _manualUrgent = v),
                ),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _pickEndTime,
                    icon: const Icon(Icons.schedule),
                    label: Text(
                      _endedAtUtc == null
                          ? 'Optional End Time'
                          : 'Ended: ${DateFormat.Hm().format(_endedAtUtc!.toLocal())}',
                    ),
                  ),
                  if (_endedAtUtc != null)
                    IconButton(
                      tooltip: 'Clear end time',
                      onPressed: () => setState(() => _endedAtUtc = null),
                      icon: const Icon(Icons.clear),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('symptom_notes_field'),
                controller: _notesController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Notes',
                  hintText: 'Context, triggers, behavior before/after...',
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    key: const Key('attach_photo_btn'),
                    onPressed: () => _pickMedia(isVideo: false),
                    icon: const Icon(Icons.photo_camera_outlined),
                    label: const Text('Attach Photo'),
                  ),
                  OutlinedButton.icon(
                    key: const Key('attach_video_btn'),
                    onPressed: () => _pickMedia(isVideo: true),
                    icon: const Icon(Icons.videocam_outlined),
                    label: const Text('Attach Video'),
                  ),
                ],
              ),
              if (_attachments.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (int i = 0; i < _attachments.length; i++)
                      InputChip(
                        avatar: Icon(
                          _attachments[i].mediaType == 'video'
                              ? Icons.videocam
                              : Icons.image,
                          size: 18,
                        ),
                        label: Text(p.basename(_attachments[i].localFilePath)),
                        onDeleted: () =>
                            setState(() => _attachments.removeAt(i)),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 20),
              FilledButton.icon(
                key: const Key('save_symptom_button'),
                onPressed: _saving ? null : _save,
                icon: const Icon(Icons.check),
                label: const Text('Save Symptom Log'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class EmergencyWarningBanner extends StatelessWidget {
  const EmergencyWarningBanner({
    super.key,
    required this.matchedKeywords,
    this.vetName,
    this.vetPhone,
  });

  final List<String> matchedKeywords;
  final String? vetName;
  final String? vetPhone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      color: colors.errorContainer,
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.emergency, color: colors.onErrorContainer, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Urgent Symptom Detected',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: colors.onErrorContainer,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Not a diagnosis — contact your vet immediately.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onErrorContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (matchedKeywords.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Matched: ${matchedKeywords.join(', ')}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onErrorContainer,
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Text(
                    vetPhone != null && vetPhone!.trim().isNotEmpty
                        ? 'Saved Vet${vetName != null && vetName!.trim().isNotEmpty ? ' ($vetName)' : ''}: $vetPhone'
                        : 'No vet phone saved — add one in your pet profile.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onErrorContainer,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
