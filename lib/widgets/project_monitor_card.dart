import 'package:flutter/material.dart';

import '../services/stable_hash.dart';
import '../theme/pulse_colors.dart';
import '../theme/pulse_dimensions.dart';
import '../theme/pulse_typography.dart';
import 'pulse_trace.dart';
import 'status_badge.dart';

class ProjectMonitorCard extends StatelessWidget {
  const ProjectMonitorCard({
    super.key,
    required this.id,
    required this.name,
    required this.status,
    this.description = '',
    this.metrics,
    this.onTap,
    this.onEdit,
  });

  final String id;
  final String name;
  final String description;
  final RiskStatus? status;
  final ({int assets, int critical, int drift})? metrics;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final risk = status;
    final readings = metrics;
    final colors = PulseColors.of(context);
    final accent = risk == null ? colors.line : colors.riskFill(risk);
    final foreground = risk == null ? colors.textMuted : colors.riskText(risk);
    final type = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Ink(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.alphaBlend(
                      accent.withValues(alpha: .14), colors.surface),
                  colors.surface,
                ],
              ),
            ),
            child: InkWell(
              onTap: onTap,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(height: 3, child: ColoredBox(color: accent)),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: .15),
                            borderRadius: BorderRadius.circular(
                                PulseDimensions.tileRadius),
                          ),
                          child: Icon(Icons.monitor_heart_outlined,
                              color: foreground),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(name, style: type.titleLarge),
                              if (description.isNotEmpty)
                                Text(description,
                                    style: type.bodySmall,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(Icons.arrow_outward, color: foreground),
                      ],
                    ),
                  ),
                  if (risk != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          PulseTrace(
                            status: risk,
                            seed: stableHash(id),
                            height: 96,
                          ),
                          const SizedBox(height: 12),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: StatusBadge(status: risk),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (readings != null || onEdit != null) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
              child: Row(
                children: [
                  if (readings == null)
                    const Spacer()
                  else
                    Expanded(
                      child: Wrap(
                        spacing: 16,
                        runSpacing: 8,
                        children: [
                          _MonitorMetric('Aset', readings.assets),
                          _MonitorMetric('CVE kritis', readings.critical,
                              color: readings.critical > 0
                                  ? colors.riskText(RiskStatus.critical)
                                  : null),
                          _MonitorMetric('Aset berubah', readings.drift,
                              color: readings.drift > 0
                                  ? colors.driftText()
                                  : null),
                        ],
                      ),
                    ),
                  if (onEdit != null)
                    IconButton(
                      tooltip: 'Ubah proyek',
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MonitorMetric extends StatelessWidget {
  const _MonitorMetric(this.label, this.value, {this.color});

  final String label;
  final int value;
  final Color? color;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$value', style: PulseTypography.number.copyWith(color: color)),
          Text(label, style: Theme.of(context).textTheme.labelSmall),
        ],
      );
}
