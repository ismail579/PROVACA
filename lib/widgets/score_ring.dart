import 'package:flutter/material.dart';

/// 100 üzerinden puanı halka şeklinde gösterir. Renk puana göre değişir.
class ScoreRing extends StatelessWidget {
  final int score;
  final double size;
  const ScoreRing({super.key, required this.score, this.size = 120});

  static Color colorFor(int score) {
    if (score >= 75) return Colors.green;
    if (score >= 50) return Colors.orange;
    return Colors.red;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = colorFor(score);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Animasyonla 0'dan puana kadar dolar.
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: score / 100),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (_, v, _) => CircularProgressIndicator(
              value: v,
              strokeWidth: size * 0.08,
              color: color,
              backgroundColor: color.withValues(alpha: 0.15),
              strokeCap: StrokeCap.round,
            ),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('$score',
                    style: theme.textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: size * 0.3,
                    )),
                Text('/ 100', style: theme.textTheme.labelMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
