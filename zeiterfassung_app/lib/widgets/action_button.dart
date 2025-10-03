import 'package:flutter/material.dart';

enum ButtonSize { large, medium }

class ActionButton extends StatelessWidget {
  final String title;
  final VoidCallback? onPressed;
  final ButtonSize size;
  final bool isEnabled;

  const ActionButton({
    super.key,
    required this.title,
    required this.onPressed,
    this.size = ButtonSize.medium,
    this.isEnabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final buttonWidth = size == ButtonSize.large ? 280.0 : 200.0;
    final buttonHeight = size == ButtonSize.large ? 80.0 : 60.0;
    final fontSize = size == ButtonSize.large ? 24.0 : 18.0;

    return SizedBox(
      width: buttonWidth,
      height: buttonHeight,
      child: ElevatedButton(
        onPressed: isEnabled ? onPressed : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: Theme.of(context).colorScheme.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: Colors.grey[300],
          disabledForegroundColor: Colors.grey[600],
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 4,
        ),
        child: Text(
          title,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
