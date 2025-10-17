enum ActionType {
  start,      // Arbeitsbeginn
  end,        // Arbeitsende
  pauseStart, // Pause beginnen
  pauseEnd,   // Pause beenden
}

extension ActionTypeExtension on ActionType {
  /// Deutsche Anzeigenamen für die UI
  String get displayName {
    switch (this) {
      case ActionType.start:
        return 'Arbeitsbeginn';
      case ActionType.end:
        return 'Arbeitsende';
      case ActionType.pauseStart:
        return 'Pause beginnen';
      case ActionType.pauseEnd:
        return 'Pause beenden';
    }
  }

  /// Backend-kompatible Namen für API-Calls
  String get apiName {
    switch (this) {
      case ActionType.start:
        return 'start';
      case ActionType.end:
        return 'end';
      case ActionType.pauseStart:
        return 'pause_start';
      case ActionType.pauseEnd:
        return 'pause_end';
    }
  }

  /// Erstellt ActionType aus Backend-String
  static ActionType fromApiName(String apiName) {
    switch (apiName) {
      case 'start':
        return ActionType.start;
      case 'end':
        return ActionType.end;
      case 'pause_start':
        return ActionType.pauseStart;
      case 'pause_end':
        return ActionType.pauseEnd;
      default:
        throw ArgumentError('Unknown action type: $apiName');
    }
  }
}
