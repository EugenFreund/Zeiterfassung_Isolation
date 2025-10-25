/// Response-Model für Passwort-Setup
/// 
/// Enthält das Ergebnis des Passwort-Setup-Vorgangs
class SetPasswordResponse {
  final bool success;
  final String message;
  final String? errorMessage;
  final String? errorCode;

  SetPasswordResponse({
    required this.success,
    required this.message,
    this.errorMessage,
    this.errorCode,
  });

  /// Prüft ob das Passwort erfolgreich gesetzt wurde
  bool get isSuccessful => success;

  /// Gibt die anzuzeigende Nachricht zurück (Erfolg oder Fehler)
  String get displayMessage => errorMessage ?? message;

  /// Erstellt SetPasswordResponse aus JSON
  factory SetPasswordResponse.fromJson(Map<String, dynamic> json) {
    return SetPasswordResponse(
      success: json['success'] as bool? ?? false,
      message: json['message'] as String? ?? '',
      errorMessage: json['errorMessage'] as String?,
      errorCode: json['errorCode'] as String?,
    );
  }

  /// Erstellt eine erfolgreiche Response
  factory SetPasswordResponse.success({
    String? message,
  }) {
    return SetPasswordResponse(
      success: true,
      message: message ?? 'Passwort erfolgreich gesetzt',
    );
  }

  /// Erstellt eine Fehler-Response
  factory SetPasswordResponse.error({
    required String errorMessage,
    String? errorCode,
  }) {
    return SetPasswordResponse(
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
      'errorMessage': errorMessage,
      'errorCode': errorCode,
    };
  }

  /// Erstellt eine Kopie mit geänderten Werten
  SetPasswordResponse copyWith({
    bool? success,
    String? message,
    String? errorMessage,
    String? errorCode,
  }) {
    return SetPasswordResponse(
      success: success ?? this.success,
      message: message ?? this.message,
      errorMessage: errorMessage ?? this.errorMessage,
      errorCode: errorCode ?? this.errorCode,
    );
  }

  @override
  String toString() {
    return 'SetPasswordResponse(success: $success, message: $message, errorMessage: $errorMessage, errorCode: $errorCode)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SetPasswordResponse &&
        other.success == success &&
        other.message == message &&
        other.errorMessage == errorMessage &&
        other.errorCode == errorCode;
  }

  @override
  int get hashCode {
    return Object.hash(success, message, errorMessage, errorCode);
  }
}