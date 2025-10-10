import '../models/user_profile.dart';
import 'secure_storage_service.dart';

/// Service für lokale Profilverwaltung
/// 
/// Verwaltet das User-Profil im verschlüsselten lokalen Storage
class ProfileService {
  final SecureStorageService _secureStorageService;

  ProfileService({
    required SecureStorageService secureStorageService,
  }) : _secureStorageService = secureStorageService;

  /// Lädt das aktuelle User-Profil
  /// 
  /// Gibt null zurück wenn kein Profil existiert
  Future<UserProfile?> getCurrentProfile() async {
    try {
      return await _secureStorageService.getUserProfile();
    } catch (e) {
      // Bei Fehler null zurückgeben (z.B. korrupte Daten)
      return null;
    }
  }

  /// Aktualisiert das User-Profil
  /// 
  /// Speichert das aktualisierte Profil verschlüsselt
  Future<void> updateProfile(UserProfile profile) async {
    if (!profile.isValid()) {
      throw ArgumentError('Ungültiges Profil: Pflichtfelder fehlen');
    }

    await _secureStorageService.saveUserProfile(profile);
  }

  /// Prüft ob ein Profil eingerichtet ist
  /// 
  /// Gibt true zurück wenn ein gültiges Profil existiert
  Future<bool> isProfileSetup() async {
    try {
      return await _secureStorageService.hasUserProfile();
    } catch (e) {
      return false;
    }
  }
}
