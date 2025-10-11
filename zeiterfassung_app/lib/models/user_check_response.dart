/// Response-Model für die User-Überprüfung
/// 
/// Enthält das Ergebnis der User-Überprüfung
class UserCheckResponse {
  final bool success;
  final bool userExists;
  final bool? isActivated;
  final bool? needsInitialSetup;
  final bool? needsLogin;
  final String message;

  UserCheckResponse({
    required this.success,
    required this.userExists,
    this.isActivated,
    this.needsInitialSetup,
    this.needsLogin,
    required this.message,
  });

  /// Erstellt eine UserCheckResponse aus JSON
  factory UserCheckResponse.fromJson(Map<String, dynamic> json) {
    return UserCheckResponse(
      success: json['success'] as bool? ?? false,
      userExists: json['userExists'] as bool? ?? false,
      isActivated: json['isActivated'] as bool?,
      needsInitialSetup: json['needsInitialSetup'] as bool?,
      needsLogin: json['needsLogin'] as bool?,
      message: json['message'] as String? ?? '',
    );
  }

  /// Konvertiert die Response zu JSON
  Map<String, dynamic> toJson() {
    return {
      'success': success,
      'userExists': userExists,
      'isActivated': isActivated,
      'needsInitialSetup': needsInitialSetup,
      'needsLogin': needsLogin,
      'message': message,
    };
  }

  @override
  String toString() {
    return 'UserCheckResponse(success: $success, userExists: $userExists, isActivated: $isActivated, needsInitialSetup: $needsInitialSetup, needsLogin: $needsLogin, message: $message)';
  }
}