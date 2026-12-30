import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawlog/features/medications/providers/medications_providers.dart';
import 'package:pawlog/features/symptoms/providers/symptoms_providers.dart';
import 'package:pawlog/features/timeline/domain/timeline_entry.dart';
import 'package:pawlog/features/weight/providers/weight_providers.dart';

class TimelineFilterNotifier extends Notifier<TimelineFilter> {
  @override
  TimelineFilter build() => TimelineFilter.all;

  void select(TimelineFilter filter) {
    state = filter;
  }
}

final timelineFilterProvider =
    NotifierProvider<TimelineFilterNotifier, TimelineFilter>(
  TimelineFilterNotifier.new,
);

final unifiedTimelineProvider = Provider<List<TimelineEntry>>((ref) {
  final symptoms =
      ref.watch(activePetSymptomsProvider).asData?.value ?? const [];
  final attachments =
      ref.watch(allAttachmentsProvider).asData?.value ?? const [];
  final reminderLogs =
      ref.watch(activePetReminderLogsProvider).asData?.value ?? const [];
  final medications =
      ref.watch(activePetMedicationsProvider).asData?.value ?? const [];
  final weightLogs =
      ref.watch(activePetWeightsProvider).asData?.value ?? const [];

  return TimelineMerger.merge(
    symptoms: symptoms,
    attachments: attachments,
    reminderLogs: reminderLogs,
    medications: medications,
    weightLogs: weightLogs,
  );
});

final filteredTimelineProvider = Provider<List<TimelineEntry>>((ref) {
  final all = ref.watch(unifiedTimelineProvider);
  final activeFilter = ref.watch(timelineFilterProvider);
  return TimelineMerger.filter(all, activeFilter);
});
