import 'work_status.dart';
import 'location_info.dart';

class AppState {
  final WorkStatus workStatus;
  final LocationInfo? currentLocation;
  final bool isLoading;
  final String? error;
  final int pendingEntriesCount;

  AppState({
    this.workStatus = WorkStatus.notStarted,
    this.currentLocation,
    this.isLoading = false,
    this.error,
    this.pendingEntriesCount = 0,
  });

  AppState copyWith({
    WorkStatus? workStatus,
    LocationInfo? currentLocation,
    bool? isLoading,
    String? error,
    int? pendingEntriesCount,
  }) {
    return AppState(
      workStatus: workStatus ?? this.workStatus,
      currentLocation: currentLocation ?? this.currentLocation,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      pendingEntriesCount: pendingEntriesCount ?? this.pendingEntriesCount,
    );
  }
}
