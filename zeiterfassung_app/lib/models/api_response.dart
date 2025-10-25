/// Generic API Response wrapper für konsistente Response-Formate
/// 
/// Wrapper-Klasse für alle API-Responses der ASP.NET API
/// Bietet einheitliche Struktur für Erfolg/Fehler-Behandlung
class ApiResponse<T> {
  final bool success;
  final String? message;
  final T? data;
  final String? errorMessage;
  final String? errorCode;

  ApiResponse({
    required this.success,
    this.message,
    this.data,
    this.errorMessage,
    this.errorCode,
  });

  /// Erstellt eine erfolgreiche Response
  factory ApiResponse.success({
    required T data,
    String? message,
  }) {
    return ApiResponse<T>(
      success: true,
      data: data,
      message: message,
    );
  }

  /// Erstellt eine Fehler-Response
  factory ApiResponse.error({
    required String errorMessage,
    String? errorCode,
  }) {
    return ApiResponse<T>(
      success: false,
      errorMessage: errorMessage,
      errorCode: errorCode,
    );
  }

  /// Erstellt ApiResponse aus JSON
  factory ApiResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>)? fromJsonT,
  ) {
    return ApiResponse<T>(
      success: json['success'] as bool? ?? false,
      message: json['message'] as String?,
      data: json['data'] != null && fromJsonT != null
          ? fromJsonT(json['data'] as Map<String, dynamic>)
          : json['data'] as T?,
      errorMessage: json['errorMessage'] as String?,
      errorCode: json['errorCode'] as String?,
    );
  }

  /// Konvertiert zu JSON
  Map<String, dynamic> toJson() {
    return {
      'success': success,
      'message': message,
      'data': data is Map<String, dynamic> 
          ? data 
          : (data as dynamic)?.toJson?.call(),
      'errorMessage': errorMessage,
      'errorCode': errorCode,
    };
  }

  /// Prüft ob die Response erfolgreich war und Daten enthält
  bool get hasData => success && data != null;

  /// Prüft ob ein Fehler aufgetreten ist
  bool get hasError => !success || errorMessage != null;

  /// Gibt die Fehlermeldung zurück (errorMessage oder message bei Fehler)
  String? get error => errorMessage ?? (!success ? message : null);

  @override
  String toString() {
    return 'ApiResponse(success: $success, message: $message, data: $data, errorMessage: $errorMessage, errorCode: $errorCode)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ApiResponse<T> &&
        other.success == success &&
        other.message == message &&
        other.data == data &&
        other.errorMessage == errorMessage &&
        other.errorCode == errorCode;
  }

  @override
  int get hashCode {
    return Object.hash(success, message, data, errorMessage, errorCode);
  }
}