import 'package:flutter/material.dart';
import '../theme/pulse_colors.dart';
import 'pulse_heartbeat.dart';
import 'pulse_trace.dart';
import 'status_badge.dart';

class PulseBanner extends StatelessWidget {
  const PulseBanner(
      {super.key,
      required this.status,
      required this.seed,
      required this.sub,
      this.hasDrift = false,
      this.scanning = false,
      this.animate = false});
  final RiskStatus status;
  final int seed;
  final String sub;
  final bool hasDrift;
  final bool scanning;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final colors = PulseColors.of(context);
    return Card(
        color: Color.alphaBlend(
          (scanning ? colors.scanning : colors.riskFill(status))
              .withValues(alpha: .12),
          colors.surface,
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                PulseHeartbeat(
                  animate: animate && !scanning,
                  color:
                      scanning ? colors.driftText() : colors.riskText(status),
                ),
                Text('Kesehatan proyek',
                    style: Theme.of(context).textTheme.titleLarge),
                StatusBadge(status: status),
              ],
            ),
            const SizedBox(height: 16),
            PulseTrace(
                status: status,
                seed: seed,
                sub: sub,
                hasDrift: hasDrift,
                scanning: scanning,
                animate: animate,
                height: 144),
            const SizedBox(height: 12),
            Semantics(
              liveRegion: scanning,
              child: Text(scanning ? 'Memindai…' : sub,
                  style: Theme.of(context).textTheme.bodyMedium),
            ),
            if (hasDrift) ...[
              const SizedBox(height: 8),
              Row(children: [
                Icon(Icons.change_history, size: 12, color: colors.drift),
                const SizedBox(width: 4),
                Expanded(
                    child: Text('Segitiga menandai drift dependensi.',
                        style: Theme.of(context).textTheme.labelSmall)),
              ]),
            ],
          ]),
        ));
  }
}
