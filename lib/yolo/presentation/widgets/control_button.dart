// Ultralytics 🚀 AGPL-3.0 License - https://ultralytics.com/license

import 'package:flutter/material.dart';

/// A circular control button that can display an icon, image, or text
class ControlButton extends StatelessWidget {
  const ControlButton({
    super.key,
    required this.content,
    required this.onPressed,
  });

  final dynamic content;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: 24,
      backgroundColor: Colors.black.withValues(alpha: 0.2),
      child: _buildContent(),
    );
  }

  Widget _buildContent() {
    final c = content;

    if (c is IconData) {
      return IconButton(
        icon: Icon(c, color: Colors.white),
        onPressed: onPressed,
      );
    } else if (c is String && c.startsWith('assets/')) {
      return IconButton(
        icon: Image.asset(
          c,
          width: 24,
          height: 24,
          color: Colors.white,
        ),
        onPressed: onPressed,
      );
    } else if (c is String) {
      return TextButton(
        onPressed: onPressed,
        child: Text(
          c,
          style: const TextStyle(color: Colors.white, fontSize: 12),
        ),
      );
    }

    // Fallback (prevents runtime crashes)
    return const SizedBox.shrink();
  }
}
