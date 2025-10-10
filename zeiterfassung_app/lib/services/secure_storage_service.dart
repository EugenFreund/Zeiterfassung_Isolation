import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/user_profile.dart';

/// Service für verschlüsselte lokale Speicherung von User-Profilen
/// 
/// Verwendet flutter_secure_storage für plattformübergreifende
/// verschlüsselte Speicherung (Keychain auf iOS, KeyStore auf Android)
class SecureStorageService {
  final FlutterSecureStorage _secureStorage;
  
  static const String _userProfileKey = 'user_profile';

  SecureStorageService({FlutterSecureStorage? secureStorage})
      : _secureStorage = secureStorage ?? const FlutterSecureStorage();

  /// Speichert User-Profil verschlüsselt
  /// 
  /// Konvertiert das Profil zu JSON und speichert es verschlüsselt
  Future<void> saveUserProfile(UserProfile profile) async {
    try {
      final jsonString = jsonEncode(profile.toJson());
      await _secureStorage.write(
        key: _userProfileKey,
        value: jsonString,
      );
    } catch (e) {
      throw Exception('Fehler beim Speichern des User-Profils: $e');
    }
  }

  /// Lädt User-Profil aus dem verschlüsselten Speicher
  /// 
  /// Gibt null zurück wenn kein Profil existiert
  Future<UserProfile?> getUserProfile() async {
    try {
      final jsonString = await _secureStorage.read(key: _userProfileKey);
      
      if (jsonString == null) {
        return null;
      }

      final jsonMap = jsonDecode(jsonString) as Map<String, dynamic>;
      return UserProfile.fromJson(jsonMap);
    } on FormatException catch (e) {
      // Korrupte Daten - lösche und gib null zurück
      await deleteUserProfile();
      throw Exception('Korrupte Profildaten gefunden: $e');
    } catch (e) {
      throw Exception('Fehler beim Laden des User-Profils: $e');
    }
  }

  /// Löscht das User-Profil aus dem Speicher
  Future<void> deleteUserProfile() async {
    try {
      await _secureStorage.delete(key: _userProfileKey);
    } catch (e) {
      throw Exception('Fehler beim Löschen des User-Profils: $e');
    }
  }

  /// Prüft ob ein User-Profil existiert
  Future<bool> hasUserProfile() async {
    try {
      final jsonString = await _secureStorage.read(key: _userProfileKey);
      return jsonString != null && jsonString.isNotEmpty;
    } catch (e) {
      return false;
    }
  }
}
