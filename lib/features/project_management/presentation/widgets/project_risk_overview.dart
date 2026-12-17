import 'package:flutter/material.dart';

import '../../../../theme/pulse_colors.dart';
import '../../../../widgets/pulse_heartbeat.dart';
import '../../../../widgets/status_badge.dart';

class ProjectRiskOverview extends StatelessWidget {
  const ProjectRiskOverview({
    super.key,
    required this.total,
    required this.counts,
    required this.selected,
    required this.onSelected,
  });

  final int total;
  final Map<RiskStatus, int> counts;
  final RiskStatus? selected;
  final ValueChanged<RiskStatus?>? onSelected;

  static const statuses = [
    RiskStatus.critical,
    RiskStatus.warning,
    RiskStatus.healthy,
    RiskStatus.notScanned,
  ];

  @override
  Widget build(BuildContext context) {
    final colors = PulseColors.of(context);
    final type = Theme.of(context).textTheme;
    final unknown =
        total - counts.values.fold<int>(0, (sum, count) => sum + count);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [colors.heroAccent, colors.surface],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  PulseHeartbeat(color: colors.riskText(RiskStatus.healthy)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Ringkasan risiko', style: type.titleLarge),
                        Text('$total proyek dipantau', style: type.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
              if (total > 0) ...[
                const SizedBox(height: 8),
                ExcludeSemantics(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(
                      height: 10,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final status in statuses)
                            if ((counts[status] ?? 0) > 0)
                              Expanded(
                                flex: counts[status]!,
                                child:
                                    ColoredBox(color: colors.riskFill(status)),
                              ),
                          if (unknown > 0)
                            Expanded(
                              flex: unknown,
                              child: ColoredBox(color: colors.line),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    ChoiceChip(
                      label: const Text('Semua'),
                      selected: selected == null,
                      onSelected: (_) => onSelected?.call(null),
                    ),
                    for (final status in statuses)
                      ChoiceChip(
                        avatar: Icon(Icons.circle,
                            size: 10, color: colors.riskText(status)),
                        label: Text('${status.label} · ${counts[status] ?? 0}'),
                        selected: selected == status,
                        onSelected: (value) =>
                            onSelected?.call(value ? status : null),
                      ),
                  ],
                ),
                if (unknown > 0) ...[
                  const SizedBox(height: 8),
                  Text('$unknown ringkasan belum tersedia.',
                      style: type.bodySmall),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}
