import 'package:flutter/material.dart';
import '../theme/pulse_colors.dart';
import '../theme/pulse_dimensions.dart';
import '../theme/pulse_typography.dart';

class VitalTile extends StatelessWidget {
  const VitalTile({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.emphasis,
  });
  final String label;
  final String value;
  final IconData? icon;
  final Color? emphasis;

  @override
  Widget build(BuildContext context) {
    final colors = PulseColors.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: emphasis == null
              ? colors.surface
              : Color.alphaBlend(
                  emphasis!.withValues(alpha: .12), colors.surface),
          border: Border.all(color: colors.line),
          borderRadius: BorderRadius.circular(PulseDimensions.tileRadius)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (icon != null) ...[
          Icon(icon, size: 20, color: emphasis ?? colors.textMuted),
          const SizedBox(height: 8),
        ],
        Text(value,
            style: PulseTypography.number.copyWith(
              color: emphasis ?? colors.text,
              fontSize: 28,
            )),
        const SizedBox(height: 8),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ]),
    );
  }
}
