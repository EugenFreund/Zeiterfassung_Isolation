import 'work_status.dart';
import 'location_data.dart';
import 'time_entry.dart';

class AppState {
  final WorkStatus workStatus;
  final LocationData? currentLocation;
  final bool isLoading;
  final String? error;
  final List<TimeEntry> pendingEntries;

  AppState({
    this.workStatus = WorkStatus.notStarted,
    this.currentLocation,
    this.isLoading = false,
    this.error,
    this.pendingEntries = const [],
  });

  AppState copyWith({
    WorkStatus? workStatus,
    LocationData? currentLocation,
    bool? isLoading,
    String? error,
    List<TimeEntry>? pendingEntries,
  }) {
    return AppState(
      workStatus: workStatus ?? this.workStatus,
      currentLocation: currentLocation ?? this.currentLocation,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      // Erstelle immer eine neue Liste, damit Flutter die Änderung erkennt
      pendingEntries: pendingEntries != null ? List.from(pendingEntries) : this.pendingEntries,
    );
  }
}
