/// Response-Model für Benutzer-Verifizierung
/// 
/// Enthält das Ergebnis der Benutzer-Verifizierung im ASP.NET API Format
class VerifyUserResponse {
  final bool success;
  final String message;
  final String? userId;
  final String? errorMessage;
  final String? errorCode;

  VerifyUserResponse({
    required this.success,
    required this.message,
    this.userId,
    this.errorMessage,
    this.errorCode,
  });

  /// Prüft ob die Verifizierung erfolgreich war
  bool get isSuccessful => success && userId != null && userId!.isNotEmpty;

  /// Gibt die anzuzeigende Nachricht zurück (Erfolg oder Fehler)
  String get displayMessage => errorMessage ?? message;

  /// Erstellt VerifyUserResponse aus JSON
  factory VerifyUserResponse.fromJson(Map<String, dynamic> json) {
    return VerifyUserResponse(
      success: json['success'] as bool? ?? false,
      message: json['message'] as String? ?? '',
      userId: json['data']?['userId'] as String? ?? json['userId'] as String?,
      errorMessage: json['errorMessage'] as String?,
      errorCode: json['errorCode'] as String?,
    );
  }

  /// Erstellt eine erfolgreiche Response
  factory VerifyUserResponse.success({
    required String userId,
    String? message,
  }) {
    return VerifyUserResponse(
      success: true,
      message: message ?? 'Benutzer erfolgreich verifiziert',
      userId: userId,
    );
  }

  /// Erstellt eine Fehler-Response
  factory VerifyUserResponse.error({
    required String errorMessage,
    String? errorCode,
  }) {
    return VerifyUserResponse(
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
      'data': userId != null ? {'userId': userId} : null,
      'errorMessage': errorMessage,
      'errorCode': errorCode,
    };
  }

  /// Erstellt eine Kopie mit geänderten Werten
  VerifyUserResponse copyWith({
    bool? success,
    String? message,
    String? userId,
    String? errorMessage,
    String? errorCode,
  }) {
    return VerifyUserResponse(
      success: success ?? this.success,
      message: message ?? this.message,
      userId: userId ?? this.userId,
      errorMessage: errorMessage ?? this.errorMessage,
      errorCode: errorCode ?? this.errorCode,
    );
  }

  @override
  String toString() {
    return 'VerifyUserResponse(success: $success, message: $message, userId: $userId, errorMessage: $errorMessage, errorCode: $errorCode)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is VerifyUserResponse &&
        other.success == success &&
        other.message == message &&
        other.userId == userId &&
        other.errorMessage == errorMessage &&
        other.errorCode == errorCode;
  }

  @override
  int get hashCode {
    return Object.hash(success, message, userId, errorMessage, errorCode);
  }
}