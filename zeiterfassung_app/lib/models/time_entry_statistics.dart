/// Model für Zeiterfassungsstatistiken
/// 
/// Enthält aggregierte Daten für Analysen und Übersichten
class TimeEntryStatistics {
  final double totalHours;
  final int totalDays;
  final double averageHoursPerDay;
  final int totalEntries;
  final DateTime? firstEntryDate;
  final DateTime? lastEntryDate;
  final Map<String, int> entriesByType;
  final Map<String, double> hoursByDay;
  final double? currentMonthHours;
  final double? previousMonthHours;

  TimeEntryStatistics({
    required this.totalHours,
    required this.totalDays,
    required this.averageHoursPerDay,
    required this.totalEntries,
    this.firstEntryDate,
    this.lastEntryDate,
    required this.entriesByType,
    required this.hoursByDay,
    this.currentMonthHours,
    this.previousMonthHours,
  });

  /// Prüft ob Statistiken verfügbar sind
  bool get hasData => totalEntries > 0;

  /// Berechnet die Änderung zum Vormonat in Prozent
  double? get monthlyChangePercent {
    if (currentMonthHours == null || previousMonthHours == null || previousMonthHours == 0) {
      return null;
    }
    return ((currentMonthHours! - previousMonthHours!) / previousMonthHours!) * 100;
  }

  /// Gibt die produktivsten Wochentage zurück
  List<MapEntry<String, double>> get topWorkDays {
    final sortedDays = hoursByDay.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return sortedDays.take(3).toList();
  }

  /// Erstellt TimeEntryStatistics aus JSON
  factory TimeEntryStatistics.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>? ?? json;
    
    return TimeEntryStatistics(
      totalHours: (data['totalHours'] as num?)?.toDouble() ?? 0.0,
      totalDays: data['totalDays'] as int? ?? 0,
      averageHoursPerDay: (data['averageHoursPerDay'] as num?)?.toDouble() ?? 0.0,
      totalEntries: data['totalEntries'] as int? ?? 0,
      firstEntryDate: data['firstEntryDate'] != null
          ? DateTime.parse(data['firstEntryDate'] as String)
          : null,
      lastEntryDate: data['lastEntryDate'] != null
          ? DateTime.parse(data['lastEntryDate'] as String)
          : null,
      entriesByType: _parseEntriesByType(data['entriesByType']),
      hoursByDay: _parseHoursByDay(data['hoursByDay']),
      currentMonthHours: (data['currentMonthHours'] as num?)?.toDouble(),
      previousMonthHours: (data['previousMonthHours'] as num?)?.toDouble(),
    );
  }

  /// Parst entriesByType aus JSON
  static Map<String, int> _parseEntriesByType(dynamic data) {
    if (data is! Map<String, dynamic>) return {};
    
    final result = <String, int>{};
    data.forEach((key, value) {
      if (value is int) {
        result[key] = value;
      } else if (value is num) {
        result[key] = value.toInt();
      }
    });
    return result;
  }

  /// Parst hoursByDay aus JSON
  static Map<String, double> _parseHoursByDay(dynamic data) {
    if (data is! Map<String, dynamic>) return {};
    
    final result = <String, double>{};
    data.forEach((key, value) {
      if (value is double) {
        result[key] = value;
      } else if (value is num) {
        result[key] = value.toDouble();
      }
    });
    return result;
  }

  /// Konvertiert zu JSON
  Map<String, dynamic> toJson() {
    return {
      'totalHours': totalHours,
      'totalDays': totalDays,
      'averageHoursPerDay': averageHoursPerDay,
      'totalEntries': totalEntries,
      'firstEntryDate': firstEntryDate?.toIso8601String(),
      'lastEntryDate': lastEntryDate?.toIso8601String(),
      'entriesByType': entriesByType,
      'hoursByDay': hoursByDay,
      'currentMonthHours': currentMonthHours,
      'previousMonthHours': previousMonthHours,
    };
  }

  /// Erstellt eine Kopie mit geänderten Werten
  TimeEntryStatistics copyWith({
    double? totalHours,
    int? totalDays,
    double? averageHoursPerDay,
    int? totalEntries,
    DateTime? firstEntryDate,
    DateTime? lastEntryDate,
    Map<String, int>? entriesByType,
    Map<String, double>? hoursByDay,
    double? currentMonthHours,
    double? previousMonthHours,
  }) {
    return TimeEntryStatistics(
      totalHours: totalHours ?? this.totalHours,
      totalDays: totalDays ?? this.totalDays,
      averageHoursPerDay: averageHoursPerDay ?? this.averageHoursPerDay,
      totalEntries: totalEntries ?? this.totalEntries,
      firstEntryDate: firstEntryDate ?? this.firstEntryDate,
      lastEntryDate: lastEntryDate ?? this.lastEntryDate,
      entriesByType: entriesByType ?? this.entriesByType,
      hoursByDay: hoursByDay ?? this.hoursByDay,
      currentMonthHours: currentMonthHours ?? this.currentMonthHours,
      previousMonthHours: previousMonthHours ?? this.previousMonthHours,
    );
  }

  @override
  String toString() {
    return 'TimeEntryStatistics(totalHours: $totalHours, totalDays: $totalDays, '
           'averageHoursPerDay: $averageHoursPerDay, totalEntries: $totalEntries)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TimeEntryStatistics &&
        other.totalHours == totalHours &&
        other.totalDays == totalDays &&
        other.averageHoursPerDay == averageHoursPerDay &&
        other.totalEntries == totalEntries &&
        other.firstEntryDate == firstEntryDate &&
        other.lastEntryDate == lastEntryDate;
  }

  @override
  int get hashCode {
    return Object.hash(
      totalHours,
      totalDays,
      averageHoursPerDay,
      totalEntries,
      firstEntryDate,
      lastEntryDate,
    );
  }
}