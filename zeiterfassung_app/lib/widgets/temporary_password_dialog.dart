import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Ein wiederverwendbarer Dialog zur Anzeige von temporären Passwörtern
///
/// Zeigt eine Erfolgsmeldung, das Passwort in einer Monospace-Box
/// und bietet eine Schaltfläche zum Kopieren in die Zwischenablage.
class TemporaryPasswordDialog extends StatelessWidget {
  final String title;
  final String message;
  final String temporaryPassword;
  final String? userName;

  const TemporaryPasswordDialog({
    super.key,
    required this.title,
    required this.message,
    required this.temporaryPassword,
    this.userName,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.check_circle, color: Colors.green),
          const SizedBox(width: 8),
          Flexible(child: Text(title, overflow: TextOverflow.ellipsis)),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(message, style: const TextStyle(fontSize: 14)),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Temporäres Passwort:',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: Colors.grey.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          temporaryPassword,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.copy, size: 20),
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(text: temporaryPassword),
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Passwort in Zwischenablage kopiert',
                                ),
                                duration: Duration(seconds: 2),
                              ),
                            );
                          }
                        },
                        tooltip: 'In Zwischenablage kopieren',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.orange.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
            ),
            child: const Row(
              children: [
                Icon(Icons.warning, color: Colors.orange, size: 20),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Bitte teilen Sie das temporäre Passwort sicher mit und bitten Sie den Benutzer, es nach der ersten Anmeldung sofort zu ändern.',
                    style: TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Schließen'),
        ),
      ],
    );
  }

  /// Hilfsmethode zum Anzeigen des Dialogs
  static Future<void> show(
    BuildContext context, {
    required String title,
    required String message,
    required String temporaryPassword,
    String? userName,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => TemporaryPasswordDialog(
        title: title,
        message: message,
        temporaryPassword: temporaryPassword,
        userName: userName,
      ),
    );
  }
}
