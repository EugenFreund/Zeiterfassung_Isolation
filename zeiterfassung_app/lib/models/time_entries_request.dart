/// Request-Model für Zeiteinträge-Abfrage
class TimeEntriesRequest {
  final String userId;
  final String? startDate;
  final String? endDate;
  final int? limit;

  TimeEntriesRequest({
    required this.userId,
    this.startDate,
    this.endDate,
    this.limit,
  });

  /// Konvertiert den Request zu JSON für die Backend-Kommunikation
  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{
      'userId': userId,
    };

    if (startDate != null && startDate!.isNotEmpty) {
      json['startDate'] = startDate;
    }

    if (endDate != null && endDate!.isNotEmpty) {
      json['endDate'] = endDate;
    }

    if (limit != null) {
      json['limit'] = limit;
    }

    return json;
  }

  /// Validiert die Eingaben
  bool isValid() {
    return userId.trim().isNotEmpty;
  }

  @override
  String toString() {
    return 'TimeEntriesRequest(userId: $userId, startDate: $startDate, endDate: $endDate, limit: $limit)';
  }
}