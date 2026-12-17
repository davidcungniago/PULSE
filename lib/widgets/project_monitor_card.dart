import 'package:flutter/material.dart';
import '../services/stable_hash.dart';
import '../theme/pulse_colors.dart';
import 'pulse_trace.dart';
import 'status_badge.dart';

class ProjectMonitorCard extends StatelessWidget {
  const ProjectMonitorCard(
      {super.key,
      required this.id,
      required this.name,
      required this.status,
      this.description = '',
      this.summary,
      this.onTap});
  final String id;
  final String name;
  final String description;
  final RiskStatus? status;
  final String? summary;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final risk = status;
    final colors = PulseColors.of(context);
    return Card(
        color: risk == null
            ? colors.surface
            : Color.alphaBlend(
                colors.riskFill(risk).withValues(alpha: .07), colors.surface),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.folder_outlined,
                          color: risk == null ? null : colors.riskText(risk)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(name,
                            style: Theme.of(context).textTheme.titleMedium),
                      ),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                  if (description.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(description,
                        style: Theme.of(context).textTheme.bodySmall),
                  ],
                  if (risk != null) ...[
                    const SizedBox(height: 16),
                    PulseTrace(
                        status: risk,
                        seed: stableHash(id),
                        height: 64,
                        animate: false),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        StatusBadge(status: risk),
                        if (summary != null)
                          Text(summary!,
                              style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ],
                ],
              )),
        ));
  }
}
