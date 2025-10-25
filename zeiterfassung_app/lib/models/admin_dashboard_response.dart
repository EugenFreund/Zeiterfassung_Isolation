/// Response-Model für Admin-Dashboard-Statistiken
/// 
/// Enthält Übersichtsdaten für das Admin-Dashboard
class AdminDashboardResponse {
  final bool success;
  final String message;
  final AdminDashboardData? data;
  final String? errorMessage;
  final String? errorCode;

  AdminDashboardResponse({
    required this.success,
    required this.message,
    this.data,
    this.errorMessage,
    this.errorCode,
  });

  /// Prüft ob Daten vorhanden sind
  bool get hasData => success && data != null;

  /// Prüft ob ein Fehler aufgetreten ist
  bool get hasError => !success || errorMessage != null;

  /// Gibt die anzuzeigende Nachricht zurück (Erfolg oder Fehler)
  String get displayMessage => errorMessage ?? message;

  /// Erstellt AdminDashboardResponse aus JSON
  factory AdminDashboardResponse.fromJson(Map<String, dynamic> json) {
    return AdminDashboardResponse(
      success: json['success'] as bool? ?? false,
      message: json['message'] as String? ?? '',
      data: json['data'] != null
          ? AdminDashboardData.fromJson(json['data'] as Map<String, dynamic>)
          : null,
      errorMessage: json['errorMessage'] as String?,
      errorCode: json['errorCode'] as String?,
    );
  }

  /// Erstellt eine erfolgreiche Response
  factory AdminDashboardResponse.success({
    required AdminDashboardData data,
    String? message,
  }) {
    return AdminDashboardResponse(
      success: true,
      message: message ?? 'Dashboard-Daten erfolgreich geladen',
      data: data,
    );
  }

  /// Erstellt eine Fehler-Response
  factory AdminDashboardResponse.error({
    required String errorMessage,
    String? errorCode,
  }) {
    return AdminDashboardResponse(
      success: false,
      message: '',
      errorMessage: errorMessage,
      errorCode: errorCode,
    );
  }

  /// Konvertiert zu JSON
  Map<String, dynamic> toJson() {
    return {
      'success': success,
      'message': message,
      'data': data?.toJson(),
      'errorMessage': errorMessage,
      'errorCode': errorCode,
    };
  }

  @override
  String toString() {
    return 'AdminDashboardResponse(success: $success, hasData: $hasData, errorMessage: $errorMessage)';
  }
}

/// Dashboard-Statistiken für Admins
class AdminDashboardData {
  final int totalUsers;
  final int activeUsers;
  final int unverifiedUsers;
  final int totalTimeEntries;
  final int timeEntriesToday;
  final int timeEntriesThisWeek;
  final int timeEntriesThisMonth;
  final List<UserActivitySummary> recentActivity;
  final DateTime generatedAt;

  AdminDashboardData({
    required this.totalUsers,
    required this.activeUsers,
    required this.unverifiedUsers,
    required this.totalTimeEntries,
    required this.timeEntriesToday,
    required this.timeEntriesThisWeek,
    required this.timeEntriesThisMonth,
    required this.recentActivity,
    required this.generatedAt,
  });

  /// Anzahl inaktiver Benutzer
  int get inactiveUsers => totalUsers - activeUsers;

  /// Prozentsatz aktiver Benutzer
  double get activeUserPercentage => totalUsers > 0 ? (activeUsers / totalUsers) * 100 : 0.0;

  /// Prozentsatz unverifizierter Benutzer
  double get unverifiedUserPercentage => totalUsers > 0 ? (unverifiedUsers / totalUsers) * 100 : 0.0;

  /// Durchschnittliche Zeiteinträge pro Benutzer
  double get averageTimeEntriesPerUser => activeUsers > 0 ? totalTimeEntries / activeUsers : 0.0;

  /// Erstellt AdminDashboardData aus JSON
  factory AdminDashboardData.fromJson(Map<String, dynamic> json) {
    final recentActivityJson = json['recentActivity'] as List<dynamic>? ?? [];
    final recentActivity = recentActivityJson
        .map((item) => UserActivitySummary.fromJson(item as Map<String, dynamic>))
        .toList();

    return AdminDashboardData(
      totalUsers: json['totalUsers'] as int? ?? 0,
      activeUsers: json['activeUsers'] as int? ?? 0,
      unverifiedUsers: json['unverifiedUsers'] as int? ?? 0,
      totalTimeEntries: json['totalTimeEntries'] as int? ?? 0,
      timeEntriesToday: json['timeEntriesToday'] as int? ?? 0,
      timeEntriesThisWeek: json['timeEntriesThisWeek'] as int? ?? 0,
      timeEntriesThisMonth: json['timeEntriesThisMonth'] as int? ?? 0,
      recentActivity: recentActivity,
      generatedAt: json['generatedAt'] != null
          ? DateTime.parse(json['generatedAt'] as String)
          : DateTime.now(),
    );
  }

  /// Konvertiert zu JSON
  Map<String, dynamic> toJson() {
    return {
      'totalUsers': totalUsers,
      'activeUsers': activeUsers,
      'unverifiedUsers': unverifiedUsers,
      'totalTimeEntries': totalTimeEntries,
      'timeEntriesToday': timeEntriesToday,
      'timeEntriesThisWeek': timeEntriesThisWeek,
      'timeEntriesThisMonth': timeEntriesThisMonth,
      'recentActivity': recentActivity.map((e) => e.toJson()).toList(),
      'generatedAt': generatedAt.toIso8601String(),
    };
  }

  @override
  String toString() {
    return 'AdminDashboardData(totalUsers: $totalUsers, activeUsers: $activeUsers, totalTimeEntries: $totalTimeEntries)';
  }
}

/// Zusammenfassung der Benutzeraktivität
class UserActivitySummary {
  final String userId;
  final String fullName;
  final DateTime lastActivity;
  final int timeEntriesToday;
  final String activityType;

  UserActivitySummary({
    required this.userId,
    required this.fullName,
    required this.lastActivity,
    required this.timeEntriesToday,
    required this.activityType,
  });

  /// Formatierte letzte Aktivität
  String get formattedLastActivity {
    final now = DateTime.now();
    final difference = now.difference(lastActivity);
    
    if (difference.inMinutes < 60) {
      return 'vor ${difference.inMinutes} Min';
    } else if (difference.inHours < 24) {
      return 'vor ${difference.inHours} Std';
    } else {
      return 'vor ${difference.inDays} Tagen';
    }
  }

  /// Erstellt UserActivitySummary aus JSON
  factory UserActivitySummary.fromJson(Map<String, dynamic> json) {
    return UserActivitySummary(
      userId: json['userId'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      lastActivity: json['lastActivity'] != null
          ? DateTime.parse(json['lastActivity'] as String)
          : DateTime.now(),
      timeEntriesToday: json['timeEntriesToday'] as int? ?? 0,
      activityType: json['activityType'] as String? ?? '',
    );
  }

  /// Konvertiert zu JSON
  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'fullName': fullName,
      'lastActivity': lastActivity.toIso8601String(),
      'timeEntriesToday': timeEntriesToday,
      'activityType': activityType,
    };
  }

  @override
  String toString() {
    return 'UserActivitySummary(userId: $userId, fullName: $fullName, lastActivity: $lastActivity, timeEntriesToday: $timeEntriesToday)';
  }
}