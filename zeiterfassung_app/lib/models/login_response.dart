/// Response-Model für JWT-basierte Anmeldung
///
/// Enthält JWT-Token und Benutzerinformationen nach erfolgreicher Anmeldung
class LoginResponse {
  final bool success;
  final String token;
  final String userId;
  final String firstName;
  final String lastName;
  final String role;
  final bool isAdmin;
  final DateTime expiresAt;
  final String message;
  final bool needsPasswordReset;

  LoginResponse({
    required this.success,
    required this.token,
    required this.userId,
    required this.firstName,
    required this.lastName,
    required this.role,
    required this.isAdmin,
    required this.expiresAt,
    required this.message,
    this.needsPasswordReset = false,
  });

  /// Vollständiger Name des Benutzers
  String get fullName => '$firstName $lastName';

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
    if (json['userId'] == null || json['userId'].toString().isEmpty) {
      throw ArgumentError('userId ist erforderlich');
    }

    final needsPasswordReset = json['needsPasswordReset'] as bool? ?? false;

    // Wenn Passwort-Reset nötig ist, darf der Token leer sein
    if (!needsPasswordReset &&
        (json['token'] == null || json['token'].toString().isEmpty)) {
      throw ArgumentError('JWT Token ist erforderlich');
    }

    return LoginResponse(
      success: json['success'] as bool? ?? true,
      token: (json['token'] as String?) ?? '',
      userId: json['userId'] as String,
      firstName: json['firstName'] as String? ?? '',
      lastName: json['lastName'] as String? ?? '',
      role: json['role'] as String? ?? 'user',
      isAdmin: json['isAdmin'] as bool? ?? false,
      expiresAt: json['expiresAt'] != null
          ? DateTime.parse(json['expiresAt'] as String)
          : DateTime.now().add(const Duration(hours: 24)), // Fallback: 24h
      message: json['message'] as String? ?? 'Login erfolgreich',
      needsPasswordReset: needsPasswordReset,
    );
  }

  /// Konvertiert zu JSON
  Map<String, dynamic> toJson() {
    return {
      'success': success,
      'token': token,
      'userId': userId,
      'firstName': firstName,
      'lastName': lastName,
      'role': role,
      'isAdmin': isAdmin,
      'expiresAt': expiresAt.toIso8601String(),
      'message': message,
      'needsPasswordReset': needsPasswordReset,
    };
  }

  /// Erstellt eine Kopie mit geänderten Werten
  LoginResponse copyWith({
    bool? success,
    String? token,
    String? userId,
    String? firstName,
    String? lastName,
    String? role,
    bool? isAdmin,
    DateTime? expiresAt,
    String? message,
    bool? needsPasswordReset,
  }) {
    return LoginResponse(
      success: success ?? this.success,
      token: token ?? this.token,
      userId: userId ?? this.userId,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      role: role ?? this.role,
      isAdmin: isAdmin ?? this.isAdmin,
      expiresAt: expiresAt ?? this.expiresAt,
      message: message ?? this.message,
      needsPasswordReset: needsPasswordReset ?? this.needsPasswordReset,
    );
  }

  @override
  String toString() {
    return 'LoginResponse(success: $success, userId: $userId, fullName: $fullName, role: $role, isAdmin: $isAdmin, expiresAt: $expiresAt)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is LoginResponse &&
        other.success == success &&
        other.token == token &&
        other.userId == userId &&
        other.firstName == firstName &&
        other.lastName == lastName &&
        other.role == role &&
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
      firstName,
      lastName,
      role,
      isAdmin,
      expiresAt,
      message,
    );
  }
}
