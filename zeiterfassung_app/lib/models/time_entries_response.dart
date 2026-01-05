import 'time_entry_response_new.dart';

/// Response-Model für Listen von Zeiterfassungseinträgen mit Pagination
/// 
/// Wird für GET /api/v1/timeentries verwendet
class TimeEntriesResponse {
  final bool success;
  final String message;
  final List<TimeEntryResponseNew> entries;
  final int totalCount;
  final int pageNumber;
  final int pageSize;
  final bool hasNextPage;
  final bool hasPreviousPage;
  final String? errorMessage;
  final String? errorCode;

  TimeEntriesResponse({
    required this.success,
    required this.message,
    required this.entries,
    required this.totalCount,
    required this.pageNumber,
    required this.pageSize,
    required this.hasNextPage,
    required this.hasPreviousPage,
    this.errorMessage,
    this.errorCode,
  });

  /// Anzahl der Einträge auf der aktuellen Seite
  int get currentPageCount => entries.length;

  /// Gesamtanzahl der Seiten
  int get totalPages {
    if (pageSize <= 0) return 1;
    return (totalCount / pageSize).ceil();
  }

  /// Prüft ob Daten vorhanden sind
  bool get hasData => success && entries.isNotEmpty;

  /// Prüft ob ein Fehler aufgetreten ist
  bool get hasError => !success || errorMessage != null;

  /// Gibt die anzuzeigende Nachricht zurück (Erfolg oder Fehler)
  String get displayMessage => errorMessage ?? message;

  /// Erstellt TimeEntriesResponse aus JSON
  factory TimeEntriesResponse.fromJson(Map<String, dynamic> json) {
    // Check if this is wrapped in a data object or direct response
    List<dynamic> entriesJson;
    Map<String, dynamic> dataSource;
    
    if (json.containsKey('data') && json['data'] is Map<String, dynamic>) {
      // Wrapped format: { "success": true, "data": { "entries": [...] } }
      dataSource = json['data'] as Map<String, dynamic>;
      entriesJson = dataSource['entries'] as List<dynamic>? ?? [];
    } else if (json.containsKey('timeEntries')) {
      // Direct format: { "success": true, "timeEntries": [...] }
      dataSource = json;
      entriesJson = json['timeEntries'] as List<dynamic>? ?? [];
    } else {
      // Fallback: empty response
      dataSource = {};
      entriesJson = [];
    }
    
    final entries = entriesJson
        .map((item) => TimeEntryResponseNew.fromJson(item as Map<String, dynamic>))
        .toList();

    // Sichere Werte für pageSize und pageNumber
    final pageSize = (dataSource['pageSize'] as int? ?? entries.length).clamp(1, 1000);
    final pageNumber = (dataSource['pageNumber'] as int? ?? 1).clamp(1, 999999);
    final totalCount = (dataSource['totalCount'] as int? ?? entries.length).clamp(0, 999999);

    return TimeEntriesResponse(
      success: json['success'] as bool? ?? false,
      message: json['message'] as String? ?? '',
      entries: entries,
      totalCount: totalCount,
      pageNumber: pageNumber,
      pageSize: pageSize,
      hasNextPage: dataSource['hasNextPage'] as bool? ?? false,
      hasPreviousPage: dataSource['hasPreviousPage'] as bool? ?? false,
      errorMessage: json['errorMessage'] as String?,
      errorCode: json['errorCode'] as String?,
    );
  }

  /// Erstellt eine erfolgreiche Response
  factory TimeEntriesResponse.success({
    required List<TimeEntryResponseNew> entries,
    required int totalCount,
    int pageNumber = 1,
    int pageSize = 50,
    bool hasNextPage = false,
    bool hasPreviousPage = false,
    String? message,
  }) {
    return TimeEntriesResponse(
      success: true,
      message: message ?? 'Zeiteinträge erfolgreich geladen',
      entries: entries,
      totalCount: totalCount,
      pageNumber: pageNumber,
      pageSize: pageSize,
      hasNextPage: hasNextPage,
      hasPreviousPage: hasPreviousPage,
    );
  }

  /// Erstellt eine Fehler-Response
  factory TimeEntriesResponse.error({
    required String errorMessage,
    String? errorCode,
  }) {
    return TimeEntriesResponse(
      success: false,
      message: '',
      entries: [],
      totalCount: 0,
      pageNumber: 1,
      pageSize: 50,
      hasNextPage: false,
      hasPreviousPage: false,
      errorMessage: errorMessage,
      errorCode: errorCode,
    );
  }

  /// Konvertiert zu JSON
  Map<String, dynamic> toJson() {
    return {
      'success': success,
      'message': message,
      'data': {
        'entries': entries.map((e) => e.toJson()).toList(),
        'totalCount': totalCount,
        'pageNumber': pageNumber,
        'pageSize': pageSize,
        'hasNextPage': hasNextPage,
        'hasPreviousPage': hasPreviousPage,
      },
      'errorMessage': errorMessage,
      'errorCode': errorCode,
    };
  }

  /// Erstellt eine Kopie mit geänderten Werten
  TimeEntriesResponse copyWith({
    bool? success,
    String? message,
    List<TimeEntryResponseNew>? entries,
    int? totalCount,
    int? pageNumber,
    int? pageSize,
    bool? hasNextPage,
    bool? hasPreviousPage,
    String? errorMessage,
    String? errorCode,
  }) {
    return TimeEntriesResponse(
      success: success ?? this.success,
      message: message ?? this.message,
      entries: entries ?? this.entries,
      totalCount: totalCount ?? this.totalCount,
      pageNumber: pageNumber ?? this.pageNumber,
      pageSize: pageSize ?? this.pageSize,
      hasNextPage: hasNextPage ?? this.hasNextPage,
      hasPreviousPage: hasPreviousPage ?? this.hasPreviousPage,
      errorMessage: errorMessage ?? this.errorMessage,
      errorCode: errorCode ?? this.errorCode,
    );
  }

  @override
  String toString() {
    return 'TimeEntriesResponse(success: $success, entriesCount: ${entries.length}, totalCount: $totalCount, pageNumber: $pageNumber, pageSize: $pageSize)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TimeEntriesResponse &&
        other.success == success &&
        other.message == message &&
        other.entries.length == entries.length &&
        other.totalCount == totalCount &&
        other.pageNumber == pageNumber &&
        other.pageSize == pageSize &&
        other.hasNextPage == hasNextPage &&
        other.hasPreviousPage == hasPreviousPage &&
        other.errorMessage == errorMessage &&
        other.errorCode == errorCode;
  }

  @override
  int get hashCode {
    return Object.hash(
      success,
      message,
      entries.length,
      totalCount,
      pageNumber,
      pageSize,
      hasNextPage,
      hasPreviousPage,
      errorMessage,
      errorCode,
    );
  }
}