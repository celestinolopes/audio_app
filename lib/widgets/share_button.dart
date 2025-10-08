import 'package:flutter/material.dart';

class ShareButton extends StatelessWidget {
  final VoidCallback onPressed;
  final bool isEnabled;
  final String? tooltip;

  const ShareButton({
    super.key,
    required this.onPressed,
    this.isEnabled = true,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 60,
      height: 60,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isEnabled ? Colors.green : Colors.grey,
        boxShadow: [
          BoxShadow(
            color: (isEnabled ? Colors.green : Colors.grey).withOpacity(0.3),
            blurRadius: 8,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: isEnabled ? onPressed : null,
          child: Icon(Icons.share, color: Colors.white, size: 28),
        ),
      ),
    );
  }
}

