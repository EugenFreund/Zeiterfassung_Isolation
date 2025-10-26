/// Request-Model für die Aktualisierung von Benutzerdaten durch Admins
/// 
/// Wird für PUT /api/v1/admin/users/{id} verwendet
class UpdateUserRequest {
  final String? vorname;
  final String? nachname;
  final String? email;
  final String? rolle;
  final bool? isActivated;

  UpdateUserRequest({
    this.vorname,
    this.nachname,
    this.email,
    this.rolle,
    this.isActivated,
  });

  /// Prüft ob mindestens ein Feld für die Aktualisierung gesetzt ist
  bool hasUpdates() {
    return vorname != null ||
           nachname != null ||
           email != null ||
           rolle != null ||
           isActivated != null;
  }

  /// Validiert die Request-Daten
  bool isValid() {
    if (!hasUpdates()) return false;
    
    if (vorname != null && vorname!.trim().isEmpty) return false;
    if (nachname != null && nachname!.trim().isEmpty) return false;
    if (email != null && !_isValidEmail(email!)) return false;
    if (rolle != null && !_isValidRole(rolle!)) return false;
    
    return true;
  }

  /// Prüft ob die E-Mail-Adresse gültig ist
  bool _isValidEmail(String email) {
    final emailRegex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
    return emailRegex.hasMatch(email.trim());
  }

  /// Prüft ob die Rolle gültig ist
  bool _isValidRole(String role) {
    const validRoles = ['user', 'admin'];
    return validRoles.contains(role.toLowerCase());
  }

  /// Gibt Validierungsfehler zurück
  List<String> getValidationErrors() {
    final errors = <String>[];
    
    if (!hasUpdates()) {
      errors.add('Mindestens ein Feld muss für die Aktualisierung angegeben werden');
    }
    
    if (vorname != null && vorname!.trim().isEmpty) {
      errors.add('Vorname darf nicht leer sein');
    }
    if (nachname != null && nachname!.trim().isEmpty) {
      errors.add('Nachname darf nicht leer sein');
    }
    if (email != null && !_isValidEmail(email!)) {
      errors.add('Ungültige E-Mail-Adresse');
    }
    if (rolle != null && !_isValidRole(rolle!)) {
      errors.add('Ungültige Rolle (erlaubt: user, admin)');
    }
    
    return errors;
  }

  /// Vollständiger Name des Benutzers (falls beide Namen gesetzt sind)
  String? get fullName {
    if (vorname != null && nachname != null) {
      return '$vorname $nachname';
    }
    return null;
  }

  /// Prüft ob der Benutzer als Admin aktualisiert wird
  bool get isAdminRole => rolle?.toLowerCase() == 'admin';

  /// Erstellt UpdateUserRequest aus JSON
  factory UpdateUserRequest.fromJson(Map<String, dynamic> json) {
    return UpdateUserRequest(
      vorname: json['vorname'] as String?,
      nachname: json['nachname'] as String?,
      email: json['email'] as String?,
      rolle: json['rolle'] as String?,
      isActivated: json['isActivated'] as bool?,
    );
  }

  /// Konvertiert zu JSON (nur gesetzte Felder)
  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    
    if (vorname != null) json['vorname'] = vorname!.trim();
    if (nachname != null) json['nachname'] = nachname!.trim();
    if (email != null) json['email'] = email!.trim().toLowerCase();
    if (rolle != null) json['rolle'] = rolle!.toLowerCase();
    if (isActivated != null) json['isActivated'] = isActivated!;
    
    return json;
  }

  /// Erstellt eine Kopie mit geänderten Werten
  UpdateUserRequest copyWith({
    String? vorname,
    String? nachname,
    String? email,
    String? rolle,
    bool? isActivated,
  }) {
    return UpdateUserRequest(
      vorname: vorname ?? this.vorname,
      nachname: nachname ?? this.nachname,
      email: email ?? this.email,
      rolle: rolle ?? this.rolle,
      isActivated: isActivated ?? this.isActivated,
    );
  }

  @override
  String toString() {
    return 'UpdateUserRequest(vorname: $vorname, nachname: $nachname, email: $email, rolle: $rolle, isActivated: $isActivated)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UpdateUserRequest &&
        other.vorname == vorname &&
        other.nachname == nachname &&
        other.email == email &&
        other.rolle == rolle &&
        other.isActivated == isActivated;
  }

  @override
  int get hashCode {
    return Object.hash(vorname, nachname, email, rolle, isActivated);
  }
}