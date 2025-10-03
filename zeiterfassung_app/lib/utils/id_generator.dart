import 'package:uuid/uuid.dart';

class IdGenerator {
  static const _uuid = Uuid();

  /// Generiert eine eindeutige UUID für lokale IDs
  static String generateId() {
    return _uuid.v4();
  }
}
