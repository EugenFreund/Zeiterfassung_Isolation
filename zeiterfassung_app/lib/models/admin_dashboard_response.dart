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
  final int usersNeedingPasswordReset;
  final int totalTimeEntries;
  final int todayTimeEntries;
  final List<RecentActivityItem> recentActivity;

  AdminDashboardData({
    required this.totalUsers,
    required this.activeUsers,
    required this.usersNeedingPasswordReset,
    required this.totalTimeEntries,
    required this.todayTimeEntries,
    required this.recentActivity,
  });

  /// Anzahl inaktiver Benutzer
  int get inactiveUsers => totalUsers - activeUsers;

  /// Prozentsatz aktiver Benutzer
  double get activeUserPercentage => totalUsers > 0 ? (activeUsers / totalUsers) * 100 : 0.0;

  /// Prozentsatz der Benutzer, die Passwort-Reset benötigen
  double get passwordResetPercentage => totalUsers > 0 ? (usersNeedingPasswordReset / totalUsers) * 100 : 0.0;

  /// Durchschnittliche Zeiteinträge pro Benutzer
  double get averageTimeEntriesPerUser => activeUsers > 0 ? totalTimeEntries / activeUsers : 0.0;



  /// Erstellt AdminDashboardData aus JSON
  factory AdminDashboardData.fromJson(Map<String, dynamic> json) {
    final recentActivityJson = json['recentActivity'] as List<dynamic>? ?? [];
    final recentActivity = recentActivityJson
        .map((item) => RecentActivityItem.fromJson(item as Map<String, dynamic>))
        .toList();

    return AdminDashboardData(
      totalUsers: json['totalUsers'] as int? ?? 0,
      activeUsers: json['activeUsers'] as int? ?? 0,
      usersNeedingPasswordReset: json['usersNeedingPasswordReset'] as int? ?? 0,
      totalTimeEntries: json['totalTimeEntries'] as int? ?? 0,
      todayTimeEntries: json['todayTimeEntries'] as int? ?? 0,
      recentActivity: recentActivity,
    );
  }

  /// Konvertiert zu JSON
  Map<String, dynamic> toJson() {
    return {
      'totalUsers': totalUsers,
      'activeUsers': activeUsers,
      'usersNeedingPasswordReset': usersNeedingPasswordReset,
      'totalTimeEntries': totalTimeEntries,
      'todayTimeEntries': todayTimeEntries,
      'recentActivity': recentActivity.map((e) => e.toJson()).toList(),
    };
  }

  @override
  String toString() {
    return 'AdminDashboardData(totalUsers: $totalUsers, activeUsers: $activeUsers, totalTimeEntries: $totalTimeEntries, todayTimeEntries: $todayTimeEntries)';
  }
}

/// Aktuelle Aktivitätseintrag aus der API
class RecentActivityItem {
  final String type;
  final String userId;
  final String userName;
  final String description;
  final DateTime timestamp;

  RecentActivityItem({
    required this.type,
    required this.userId,
    required this.userName,
    required this.description,
    required this.timestamp,
  });

  /// Formatierte Zeit seit der Aktivität
  String get formattedTimestamp {
    final now = DateTime.now();
    final difference = now.difference(timestamp);
    
    if (difference.inMinutes < 60) {
      return 'vor ${difference.inMinutes} Min';
    } else if (difference.inHours < 24) {
      return 'vor ${difference.inHours} Std';
    } else {
      return 'vor ${difference.inDays} Tagen';
    }
  }

  /// Erstellt RecentActivityItem aus JSON
  factory RecentActivityItem.fromJson(Map<String, dynamic> json) {
    return RecentActivityItem(
      type: json['type'] as String? ?? '',
      userId: json['userId'] as String? ?? '',
      userName: json['userName'] as String? ?? '',
      description: json['description'] as String? ?? '',
      timestamp: json['timestamp'] != null
          ? DateTime.parse(json['timestamp'] as String)
          : DateTime.now(),
    );
  }

  /// Konvertiert zu JSON
  Map<String, dynamic> toJson() {
    return {
      'type': type,
      'userId': userId,
      'userName': userName,
      'description': description,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  @override
  String toString() {
    return 'RecentActivityItem(type: $type, userId: $userId, userName: $userName, description: $description, timestamp: $timestamp)';
  }
}

