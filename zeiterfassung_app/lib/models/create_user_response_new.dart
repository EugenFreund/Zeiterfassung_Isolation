/// Response-Model für die Erstellung neuer Benutzer durch Admins
/// 
/// Enthält das Ergebnis der Benutzer-Erstellung und das temporäre Passwort
class CreateUserResponseNew {
  final bool success;
  final String message;
  final String? userId;
  final String? temporaryPassword;
  final String? errorMessage;
  final String? errorCode;

  CreateUserResponseNew({
    required this.success,
    required this.message,
    this.userId,
    this.temporaryPassword,
    this.errorMessage,
    this.errorCode,
  });

  /// Prüft ob die Benutzer-Erstellung erfolgreich war
  bool get isSuccessful => success && userId != null && userId!.isNotEmpty;

  /// Prüft ob ein temporäres Passwort vorhanden ist
  bool get hasTemporaryPassword => temporaryPassword != null && temporaryPassword!.isNotEmpty;

  /// Gibt die anzuzeigende Nachricht zurück (Erfolg oder Fehler)
  String get displayMessage => errorMessage ?? message;

  /// Erstellt CreateUserResponseNew aus JSON
  factory CreateUserResponseNew.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>?;
    
    return CreateUserResponseNew(
      success: json['success'] as bool? ?? false,
      message: json['message'] as String? ?? '',
      userId: data?['userId'] as String? ?? json['userId'] as String?,
      temporaryPassword: data?['temporaryPassword'] as String? ?? json['temporaryPassword'] as String?,
      errorMessage: json['errorMessage'] as String?,
      errorCode: json['errorCode'] as String?,
    );
  }

  /// Erstellt eine erfolgreiche Response
  factory CreateUserResponseNew.success({
    required String userId,
    required String temporaryPassword,
    String? message,
  }) {
    return CreateUserResponseNew(
      success: true,
      message: message ?? 'Benutzer erfolgreich erstellt',
      userId: userId,
      temporaryPassword: temporaryPassword,
    );
  }

  /// Erstellt eine Fehler-Response
  factory CreateUserResponseNew.error({
    required String errorMessage,
    String? errorCode,
  }) {
    return CreateUserResponseNew(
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
      'data': (userId != null || temporaryPassword != null) ? {
        'userId': userId,
        'temporaryPassword': temporaryPassword,
      } : null,
      'errorMessage': errorMessage,
      'errorCode': errorCode,
    };
  }

  /// Erstellt eine Kopie mit geänderten Werten
  CreateUserResponseNew copyWith({
    bool? success,
    String? message,
    String? userId,
    String? temporaryPassword,
    String? errorMessage,
    String? errorCode,
  }) {
    return CreateUserResponseNew(
      success: success ?? this.success,
      message: message ?? this.message,
      userId: userId ?? this.userId,
      temporaryPassword: temporaryPassword ?? this.temporaryPassword,
      errorMessage: errorMessage ?? this.errorMessage,
      errorCode: errorCode ?? this.errorCode,
    );
  }

  @override
  String toString() {
    return 'CreateUserResponseNew(success: $success, message: $message, userId: $userId, hasTemporaryPassword: $hasTemporaryPassword, errorMessage: $errorMessage, errorCode: $errorCode)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CreateUserResponseNew &&
        other.success == success &&
        other.message == message &&
        other.userId == userId &&
        other.temporaryPassword == temporaryPassword &&
        other.errorMessage == errorMessage &&
        other.errorCode == errorCode;
  }

  @override
  int get hashCode {
    return Object.hash(
      success,
      message,
      userId,
      temporaryPassword,
      errorMessage,
      errorCode,
    );
  }
}