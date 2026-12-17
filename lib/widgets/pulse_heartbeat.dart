import 'package:flutter/material.dart';

class PulseHeartbeat extends StatelessWidget {
  const PulseHeartbeat({super.key, required this.color, this.animate = true});

  final Color color;
  final bool animate;

  static final _beat = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 13),
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 17),
    TweenSequenceItem(tween: Tween(begin: 0.0, end: 0.65), weight: 10),
    TweenSequenceItem(tween: Tween(begin: 0.65, end: 0.0), weight: 20),
    TweenSequenceItem(tween: ConstantTween(0.0), weight: 40),
  ]);

  @override
  Widget build(BuildContext context) {
    final motion = animate && !MediaQuery.disableAnimationsOf(context);
    return RepaintBoundary(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 3),
        duration: motion ? const Duration(milliseconds: 3600) : Duration.zero,
        builder: (context, progress, child) {
          final beat = motion ? _beat.transform(progress % 1) : 0.0;
          return SizedBox.square(
            dimension: 64,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 46 + 18 * beat,
                  height: 46 + 18 * beat,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: color.withValues(alpha: .24 + .45 * beat),
                    ),
                  ),
                ),
                Transform.scale(scale: 1 + .16 * beat, child: child),
              ],
            ),
          );
        },
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color.withValues(alpha: .16),
            shape: BoxShape.circle,
          ),
          child: SizedBox.square(
            dimension: 40,
            child: Icon(Icons.monitor_heart_outlined, color: color),
          ),
        ),
      ),
    );
  }
}
