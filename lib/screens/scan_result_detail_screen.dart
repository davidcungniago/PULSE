import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/monitoring/application/monitoring_notifier.dart';
import '../models/drift_event_model.dart';
import '../models/monitoring_models.dart';
import '../theme/pulse_colors.dart';
import '../widgets/constrained_page.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_state.dart';
import '../widgets/loading_indicator.dart';
import '../widgets/primary_button.dart';
import '../widgets/severity_badge.dart';
import '../theme/pulse_typography.dart';

class ScanResultDetailScreen extends ConsumerWidget {
  const ScanResultDetailScreen({super.key, required this.assetId});
  final String assetId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(scanDetailProvider(assetId));
    final action = ref.watch(scanActionProvider(assetId));
    return Scaffold(
      appBar: AppBar(title: const Text('Hasil pemindaian')),
      body: ConstrainedPage(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                PrimaryButton(
                  label: action.hasError ? 'Coba lagi' : 'Pindai sekarang',
                  isLoading: action.isLoading,
                  onPressed: () => ref
                      .read(scanActionProvider(assetId).notifier)
                      .scanOne(assetId),
                ),
                if (action.hasError)
                  Text('${action.error}',
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.error)),
                if (action.valueOrNull != null)
                  const Text('Pemindaian selesai.'),
              ]),
            ),
            Expanded(
              child: detail.when(
                loading: () => const LoadingIndicator(),
                error: (error, _) => ErrorState(
                    message: monitoringError(error),
                    onRetry: () => ref.invalidate(scanDetailProvider(assetId))),
                data: (data) {
                  if (data == null) {
                    return const EmptyState(
                        message: 'Belum pernah dipindai. Pindai untuk mulai.');
                  }
                  return ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Text('Perubahan dependensi (${data.drift.length})',
                          style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 8),
                      if (data.drift.isEmpty)
                        const Text('Tidak ada perubahan dependensi.')
                      else
                        Card(
                          child: Column(
                            children: [
                              for (final event in data.drift)
                                _DriftRow(event: event),
                            ],
                          ),
                        ),
                      const SizedBox(height: 24),
                      Text('Komponen (${data.components.length})',
                          style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 8),
                      if (data.components.isEmpty)
                        const EmptyState(
                            message:
                                'Tidak ada komponen dengan versi yang didukung.'),
                      ...data.components.map((component) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Card(
                              child: ListTile(
                                title: Text(
                                    '${component.name}@${component.version}',
                                    style: PulseTypography.mono),
                                subtitle: Text(
                                    'Lisensi: ${component.license.isEmpty ? 'Tidak diketahui' : component.license}\n${component.cveIds.join(', ')}'),
                                trailing:
                                    SeverityBadge(severity: component.severity),
                              ),
                            ),
                          )),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DriftRow extends StatelessWidget {
  const _DriftRow({required this.event});
  final DriftEntry event;

  @override
  Widget build(BuildContext context) {
    final icon = switch (event.type) {
      DriftEventType.added => Icons.add_circle_outline,
      DriftEventType.removed => Icons.remove_circle_outline,
      DriftEventType.changed => Icons.swap_horiz,
    };
    return ListTile(
      leading: Icon(icon, color: PulseColors.of(context).driftText()),
      title: Text(event.name, style: PulseTypography.mono),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [Text(event.label), Text(event.details)],
      ),
    );
  }
}
