import 'package:logger/logger.dart';

/// Centralized logger configuration to ensure consistency across the application.
class AppLogger {
  /// Creates a standardized [Logger] instance.
  static Logger create() {
    return Logger(
      printer: PrettyPrinter(
        methodCount: 0, // No stack traces for normal logs
        errorMethodCount: 8, // Stack traces for errors
        lineLength: 120,
        colors: true,
        printEmojis: true,
        dateTimeFormat: DateTimeFormat.none,
        noBoxingByDefault: true, // Cleaner look without ASCII boxes
      ),
    );
  }

  /// Shared instance for general use where DI is not available or necessary.
  static final Logger instance = create();
}
