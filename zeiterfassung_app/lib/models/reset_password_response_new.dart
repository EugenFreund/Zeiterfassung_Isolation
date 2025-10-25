/// Response-Model für Passwort-Reset durch Admins
/// 
/// Enthält das Ergebnis des Passwort-Resets und das neue temporäre Passwort
class ResetPasswordResponseNew {
  final bool success;
  final String message;
  final String? temporaryPassword;
  final String? errorMessage;
  final String? errorCode;

  ResetPasswordResponseNew({
    required this.success,
    required this.message,
    this.temporaryPassword,
    this.errorMessage,
    this.errorCode,
  });

  /// Prüft ob der Passwort-Reset erfolgreich war
  bool get isSuccessful => success;

  /// Prüft ob ein temporäres Passwort vorhanden ist
  bool get hasTemporaryPassword => temporaryPassword != null && temporaryPassword!.isNotEmpty;

  /// Gibt die anzuzeigende Nachricht zurück (Erfolg oder Fehler)
  String get displayMessage => errorMessage ?? message;

  /// Erstellt ResetPasswordResponseNew aus JSON
  factory ResetPasswordResponseNew.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>?;
    
    return ResetPasswordResponseNew(
      success: json['success'] as bool? ?? false,
      message: json['message'] as String? ?? '',
      temporaryPassword: data?['temporaryPassword'] as String? ?? json['temporaryPassword'] as String?,
      errorMessage: json['errorMessage'] as String?,
      errorCode: json['errorCode'] as String?,
    );
  }

  /// Erstellt eine erfolgreiche Response
  factory ResetPasswordResponseNew.success({
    required String temporaryPassword,
    String? message,
  }) {
    return ResetPasswordResponseNew(
      success: true,
      message: message ?? 'Passwort erfolgreich zurückgesetzt',
      temporaryPassword: temporaryPassword,
    );
  }

  /// Erstellt eine Fehler-Response
  factory ResetPasswordResponseNew.error({
    required String errorMessage,
    String? errorCode,
  }) {
    return ResetPasswordResponseNew(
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
      'data': temporaryPassword != null ? {
        'temporaryPassword': temporaryPassword,
      } : null,
      'errorMessage': errorMessage,
      'errorCode': errorCode,
    };
  }

  /// Erstellt eine Kopie mit geänderten Werten
  ResetPasswordResponseNew copyWith({
    bool? success,
    String? message,
    String? temporaryPassword,
    String? errorMessage,
    String? errorCode,
  }) {
    return ResetPasswordResponseNew(
      success: success ?? this.success,
      message: message ?? this.message,
      temporaryPassword: temporaryPassword ?? this.temporaryPassword,
      errorMessage: errorMessage ?? this.errorMessage,
      errorCode: errorCode ?? this.errorCode,
    );
  }

  @override
  String toString() {
    return 'ResetPasswordResponseNew(success: $success, message: $message, hasTemporaryPassword: $hasTemporaryPassword, errorMessage: $errorMessage, errorCode: $errorCode)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ResetPasswordResponseNew &&
        other.success == success &&
        other.message == message &&
        other.temporaryPassword == temporaryPassword &&
        other.errorMessage == errorMessage &&
        other.errorCode == errorCode;
  }

  @override
  int get hashCode {
    return Object.hash(
      success,
      message,
      temporaryPassword,
      errorMessage,
      errorCode,
    );
  }
}