/// Response-Model für JWT-basierte Anmeldung
/// 
/// Enthält JWT-Token und Benutzerinformationen nach erfolgreicher Anmeldung
class LoginResponse {
  final bool success;
  final String token;
  final String userId;
  final String vorname;
  final String nachname;
  final String rolle;
  final bool isAdmin;
  final DateTime expiresAt;
  final String message;

  LoginResponse({
    required this.success,
    required this.token,
    required this.userId,
    required this.vorname,
    required this.nachname,
    required this.rolle,
    required this.isAdmin,
    required this.expiresAt,
    required this.message,
  });

  /// Vollständiger Name des Benutzers
  String get fullName => '$vorname $nachname';

  /// Prüft ob der Token noch gültig ist
  bool get isTokenValid => DateTime.now().isBefore(expiresAt);

  /// Gibt die verbleibende Token-Gültigkeitsdauer zurück
  Duration get timeUntilExpiry => expiresAt.difference(DateTime.now());

  /// Prüft ob der Token bald abläuft (innerhalb der nächsten 5 Minuten)
  bool get isTokenExpiringSoon {
    final fiveMinutesFromNow = DateTime.now().add(const Duration(minutes: 5));
    return expiresAt.isBefore(fiveMinutesFromNow);
  }

  /// Erstellt LoginResponse aus JSON
  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    // Validierung der Pflichtfelder
    if (json['token'] == null || json['token'].toString().isEmpty) {
      throw ArgumentError('JWT Token ist erforderlich');
    }
    if (json['userId'] == null || json['userId'].toString().isEmpty) {
      throw ArgumentError('userId ist erforderlich');
    }

    return LoginResponse(
      success: json['success'] as bool? ?? true,
      token: json['token'] as String,
      userId: json['userId'] as String,
      vorname: json['vorname'] as String? ?? '',
      nachname: json['nachname'] as String? ?? '',
      rolle: json['rolle'] as String? ?? 'user',
      isAdmin: json['isAdmin'] as bool? ?? false,
      expiresAt: json['expiresAt'] != null
          ? DateTime.parse(json['expiresAt'] as String)
          : DateTime.now().add(const Duration(hours: 24)), // Fallback: 24h
      message: json['message'] as String? ?? 'Login erfolgreich',
    );
  }

  /// Konvertiert zu JSON
  Map<String, dynamic> toJson() {
    return {
      'success': success,
      'token': token,
      'userId': userId,
      'vorname': vorname,
      'nachname': nachname,
      'rolle': rolle,
      'isAdmin': isAdmin,
      'expiresAt': expiresAt.toIso8601String(),
      'message': message,
    };
  }

  /// Erstellt eine Kopie mit geänderten Werten
  LoginResponse copyWith({
    bool? success,
    String? token,
    String? userId,
    String? vorname,
    String? nachname,
    String? rolle,
    bool? isAdmin,
    DateTime? expiresAt,
    String? message,
  }) {
    return LoginResponse(
      success: success ?? this.success,
      token: token ?? this.token,
      userId: userId ?? this.userId,
      vorname: vorname ?? this.vorname,
      nachname: nachname ?? this.nachname,
      rolle: rolle ?? this.rolle,
      isAdmin: isAdmin ?? this.isAdmin,
      expiresAt: expiresAt ?? this.expiresAt,
      message: message ?? this.message,
    );
  }

  @override
  String toString() {
    return 'LoginResponse(success: $success, userId: $userId, fullName: $fullName, rolle: $rolle, isAdmin: $isAdmin, expiresAt: $expiresAt)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is LoginResponse &&
        other.success == success &&
        other.token == token &&
        other.userId == userId &&
        other.vorname == vorname &&
        other.nachname == nachname &&
        other.rolle == rolle &&
        other.isAdmin == isAdmin &&
        other.expiresAt == expiresAt &&
        other.message == message;
  }

  @override
  int get hashCode {
    return Object.hash(
      success,
      token,
      userId,
      vorname,
      nachname,
      rolle,
      isAdmin,
      expiresAt,
      message,
    );
  }
}