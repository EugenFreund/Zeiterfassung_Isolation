/// Request-Model für die Erstellung neuer Benutzer durch Admins
/// 
/// Wird für POST /api/v1/admin/users verwendet
class CreateUserRequestNew {
  final String vorname;
  final String nachname;
  final String email;
  final String rolle;
  final bool isActivated;

  CreateUserRequestNew({
    required this.vorname,
    required this.nachname,
    required this.email,
    required this.rolle,
    this.isActivated = true,
  });

  /// Validiert die Request-Daten
  bool isValid() {
    return vorname.trim().isNotEmpty &&
           nachname.trim().isNotEmpty &&
           email.trim().isNotEmpty &&
           _isValidEmail(email) &&
           rolle.trim().isNotEmpty &&
           _isValidRole(rolle);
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
    
    if (vorname.trim().isEmpty) {
      errors.add('Vorname ist erforderlich');
    }
    if (nachname.trim().isEmpty) {
      errors.add('Nachname ist erforderlich');
    }
    if (email.trim().isEmpty) {
      errors.add('E-Mail-Adresse ist erforderlich');
    } else if (!_isValidEmail(email)) {
      errors.add('Ungültige E-Mail-Adresse');
    }
    if (rolle.trim().isEmpty) {
      errors.add('Rolle ist erforderlich');
    } else if (!_isValidRole(rolle)) {
      errors.add('Ungültige Rolle (erlaubt: user, admin)');
    }
    
    return errors;
  }

  /// Vollständiger Name des Benutzers
  String get fullName => '$vorname $nachname';

  /// Prüft ob der Benutzer als Admin erstellt wird
  bool get isAdminRole => rolle.toLowerCase() == 'admin';

  /// Erstellt CreateUserRequestNew aus JSON
  factory CreateUserRequestNew.fromJson(Map<String, dynamic> json) {
    return CreateUserRequestNew(
      vorname: json['vorname'] as String? ?? '',
      nachname: json['nachname'] as String? ?? '',
      email: json['email'] as String? ?? '',
      rolle: json['rolle'] as String? ?? 'user',
      isActivated: json['isActivated'] as bool? ?? true,
    );
  }

  /// Konvertiert zu JSON
  Map<String, dynamic> toJson() {
    return {
      'vorname': vorname.trim(),
      'nachname': nachname.trim(),
      'email': email.trim().toLowerCase(),
      'rolle': rolle.toLowerCase(),
      'isActivated': isActivated,
    };
  }

  /// Erstellt eine Kopie mit geänderten Werten
  CreateUserRequestNew copyWith({
    String? vorname,
    String? nachname,
    String? email,
    String? rolle,
    bool? isActivated,
  }) {
    return CreateUserRequestNew(
      vorname: vorname ?? this.vorname,
      nachname: nachname ?? this.nachname,
      email: email ?? this.email,
      rolle: rolle ?? this.rolle,
      isActivated: isActivated ?? this.isActivated,
    );
  }

  @override
  String toString() {
    return 'CreateUserRequestNew(fullName: $fullName, email: $email, rolle: $rolle, isActivated: $isActivated)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CreateUserRequestNew &&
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