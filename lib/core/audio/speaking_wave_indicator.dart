import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

/// Animated 3-bar audio equalizer / soundwave indicator shown on the active
/// speaker button or word when Neural TTS is loading or playing.
class SpeakingWaveIndicator extends StatelessWidget {
  const SpeakingWaveIndicator({
    super.key,
    required this.color,
    this.size = 16,
  });

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final barWidth = (size / 5.5).clamp(2.0, 4.0);
    return SizedBox(
      width: size,
      height: size,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          for (var i = 0; i < 3; i++)
            Container(
              width: barWidth,
              height: size * (i == 1 ? 0.9 : 0.6),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(2),
              ),
            )
                .animate(
                  onPlay: (c) => c.repeat(reverse: true),
                  delay: (i * 110).ms,
                )
                .scaleY(
                  begin: 0.35,
                  end: 1.0,
                  duration: 360.ms,
                  curve: Curves.easeInOut,
                ),
        ],
      ),
    );
  }
}
