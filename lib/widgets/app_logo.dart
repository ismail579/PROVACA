import 'package:flutter/material.dart';

/// Mikrofon simgesi ve "Provaca" yazısından oluşan logo.
class AppLogo extends StatelessWidget {
  final double size;
  final bool showName;

  const AppLogo({super.key, this.size = 72, this.showName = true});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: scheme.primary,
            borderRadius: BorderRadius.circular(size * 0.28),
          ),
          child: Icon(Icons.mic_rounded, color: scheme.onPrimary, size: size * 0.55),
        ),
        if (showName) ...[
          const SizedBox(height: 16),
          Text(
            'Provaca',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ],
    );
  }
}
