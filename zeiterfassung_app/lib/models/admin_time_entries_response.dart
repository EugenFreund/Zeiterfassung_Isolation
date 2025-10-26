import 'time_entry_response_new.dart';

/// Response-Model für Admin-Zeiterfassungseinträge mit Pagination
/// 
/// Wird für GET /api/v1/admin/timeentries verwendet
class AdminTimeEntriesResponse {
  final bool success;
  final String message;
  final List<TimeEntryResponseNew> timeEntries;
  final int totalCount;
  final int page;
  final int pageSize;
  final int totalPages;
  final String? errorMessage;
  final String? errorCode;

  AdminTimeEntriesResponse({
    required this.success,
    required this.message,
    required this.timeEntries,
    required this.totalCount,
    required this.page,
    required this.pageSize,
    required this.totalPages,
    this.errorMessage,
    this.errorCode,
  });

  /// Prüft ob die Response erfolgreich war
  bool get isSuccessful => success && errorMessage == null;

  /// Prüft ob Zeiteinträge vorhanden sind
  bool get hasTimeEntries => timeEntries.isNotEmpty;

  /// Prüft ob weitere Seiten verfügbar sind
  bool get hasNextPage => page < totalPages;

  /// Prüft ob vorherige Seiten verfügbar sind
  bool get hasPreviousPage => page > 1;

  /// Nächste Seitennummer (null wenn keine weitere Seite)
  int? get nextPage => hasNextPage ? page + 1 : null;

  /// Vorherige Seitennummer (null wenn keine vorherige Seite)
  int? get previousPage => hasPreviousPage ? page - 1 : null;

  /// Start-Index der aktuellen Seite
  int get startIndex => (page - 1) * pageSize + 1;

  /// End-Index der aktuellen Seite
  int get endIndex {
    final calculatedEnd = page * pageSize;
    return calculatedEnd > totalCount ? totalCount : calculatedEnd;
  }

  /// Pagination-Info als String
  String get paginationInfo {
    if (totalCount == 0) return 'Keine Einträge gefunden';
    return 'Einträge $startIndex-$endIndex von $totalCount (Seite $page von $totalPages)';
  }

  /// Gibt die anzuzeigende Nachricht zurück (Erfolg oder Fehler)
  String get displayMessage => errorMessage ?? message;

  /// Erstellt AdminTimeEntriesResponse aus JSON
  factory AdminTimeEntriesResponse.fromJson(Map<String, dynamic> json) {
    final timeEntriesJson = json['timeEntries'] as List<dynamic>? ?? 
                           json['data'] as List<dynamic>? ?? 
                           [];
    
    final timeEntries = timeEntriesJson
        .map((entryJson) => TimeEntryResponseNew.fromJson(entryJson as Map<String, dynamic>))
        .toList();

    return AdminTimeEntriesResponse(
      success: json['success'] as bool? ?? false,
      message: json['message'] as String? ?? '',
      timeEntries: timeEntries,
      totalCount: json['totalCount'] as int? ?? timeEntries.length,
      page: json['page'] as int? ?? 1,
      pageSize: json['pageSize'] as int? ?? timeEntries.length,
      totalPages: json['totalPages'] as int? ?? 1,
      errorMessage: json['errorMessage'] as String?,
      errorCode: json['errorCode'] as String?,
    );
  }

  /// Erstellt eine erfolgreiche Response
  factory AdminTimeEntriesResponse.success({
    required List<TimeEntryResponseNew> timeEntries,
    required int totalCount,
    required int page,
    required int pageSize,
    String? message,
  }) {
    final totalPages = totalCount > 0 ? ((totalCount - 1) ~/ pageSize) + 1 : 1;
    
    return AdminTimeEntriesResponse(
      success: true,
      message: message ?? 'Zeiteinträge erfolgreich geladen',
      timeEntries: timeEntries,
      totalCount: totalCount,
      page: page,
      pageSize: pageSize,
      totalPages: totalPages,
    );
  }

  /// Erstellt eine Fehler-Response
  factory AdminTimeEntriesResponse.error({
    required String errorMessage,
    String? errorCode,
  }) {
    return AdminTimeEntriesResponse(
      success: false,
      message: '',
      timeEntries: [],
      totalCount: 0,
      page: 1,
      pageSize: 0,
      totalPages: 1,
      errorMessage: errorMessage,
      errorCode: errorCode,
    );
  }

  /// Konvertiert zu JSON
  Map<String, dynamic> toJson() {
    return {
      'success': success,
      'message': message,
      'timeEntries': timeEntries.map((e) => e.toJson()).toList(),
      'totalCount': totalCount,
      'page': page,
      'pageSize': pageSize,
      'totalPages': totalPages,
      'errorMessage': errorMessage,
      'errorCode': errorCode,
    };
  }

  /// Erstellt eine Kopie mit geänderten Werten
  AdminTimeEntriesResponse copyWith({
    bool? success,
    String? message,
    List<TimeEntryResponseNew>? timeEntries,
    int? totalCount,
    int? page,
    int? pageSize,
    int? totalPages,
    String? errorMessage,
    String? errorCode,
  }) {
    return AdminTimeEntriesResponse(
      success: success ?? this.success,
      message: message ?? this.message,
      timeEntries: timeEntries ?? this.timeEntries,
      totalCount: totalCount ?? this.totalCount,
      page: page ?? this.page,
      pageSize: pageSize ?? this.pageSize,
      totalPages: totalPages ?? this.totalPages,
      errorMessage: errorMessage ?? this.errorMessage,
      errorCode: errorCode ?? this.errorCode,
    );
  }

  @override
  String toString() {
    return 'AdminTimeEntriesResponse(success: $success, timeEntries: ${timeEntries.length}, totalCount: $totalCount, page: $page, totalPages: $totalPages)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AdminTimeEntriesResponse &&
        other.success == success &&
        other.message == message &&
        other.timeEntries == timeEntries &&
        other.totalCount == totalCount &&
        other.page == page &&
        other.pageSize == pageSize &&
        other.totalPages == totalPages &&
        other.errorMessage == errorMessage &&
        other.errorCode == errorCode;
  }

  @override
  int get hashCode {
    return Object.hash(
      success,
      message,
      timeEntries,
      totalCount,
      page,
      pageSize,
      totalPages,
      errorMessage,
      errorCode,
    );
  }
}