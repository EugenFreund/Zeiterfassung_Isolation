/// Response-Model für die Benutzer-Erstellung
/// 
/// Enthält die Antwort der Admin-API nach erfolgreicher oder
/// fehlgeschlagener Benutzer-Erstellung
class CreateUserResponse {
  final bool success;
  final String? userId;
  final String? temporaryPassword;
  final String? errorMessage;

  const CreateUserResponse({
    required this.success,
    this.userId,
    this.temporaryPassword,
    this.errorMessage,
  });

  /// Erstellt CreateUserResponse aus JSON-Daten
  factory CreateUserResponse.fromJson(Map<String, dynamic> json) {
    return CreateUserResponse(
      success: json['success'] as bool? ?? false,
      userId: json['userId'] as String?,
      temporaryPassword: json['temporaryPassword'] as String?,
      errorMessage: json['errorMessage'] as String?,
    );
  }

  /// Konvertiert CreateUserResponse zu JSON
  Map<String, dynamic> toJson() {
    return {
      'success': success,
      if (userId != null) 'userId': userId,
      if (temporaryPassword != null) 'temporaryPassword': temporaryPassword,
      if (errorMessage != null) 'errorMessage': errorMessage,
    };
  }

  /// Prüft ob die Response erfolgreich war und alle notwendigen Daten enthält
  bool isValidSuccess() {
    return success && 
           userId != null && 
           userId!.isNotEmpty &&
           temporaryPassword != null && 
           temporaryPassword!.isNotEmpty;
  }

  /// Prüft ob die Response einen Fehler enthält
  bool hasError() {
    return !success || errorMessage != null;
  }

  /// Gibt die Fehlermeldung zurück oder eine Standard-Nachricht
  String getErrorMessage() {
    if (errorMessage != null && errorMessage!.isNotEmpty) {
      return errorMessage!;
    }
    
    if (!success) {
      return 'Benutzer-Erstellung fehlgeschlagen';
    }
    
    return 'Unbekannter Fehler';
  }

  /// Erstellt eine erfolgreiche Response
  factory CreateUserResponse.success({
    required String userId,
    required String temporaryPassword,
  }) {
    return CreateUserResponse(
      success: true,
      userId: userId,
      temporaryPassword: temporaryPassword,
    );
  }

  /// Erstellt eine Fehler-Response
  factory CreateUserResponse.error(String errorMessage) {
    return CreateUserResponse(
      success: false,
      errorMessage: errorMessage,
    );
  }

  /// Erstellt eine Kopie mit geänderten Werten
  CreateUserResponse copyWith({
    bool? success,
    String? userId,
    String? temporaryPassword,
    String? errorMessage,
  }) {
    return CreateUserResponse(
      success: success ?? this.success,
      userId: userId ?? this.userId,
      temporaryPassword: temporaryPassword ?? this.temporaryPassword,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  String toString() {
    return 'CreateUserResponse(success: $success, userId: $userId, temporaryPassword: ${temporaryPassword != null ? '[HIDDEN]' : null}, errorMessage: $errorMessage)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CreateUserResponse &&
           other.success == success &&
           other.userId == userId &&
           other.temporaryPassword == temporaryPassword &&
           other.errorMessage == errorMessage;
  }

  @override
  int get hashCode {
    return Object.hash(success, userId, temporaryPassword, errorMessage);
  }
}