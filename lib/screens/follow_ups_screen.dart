import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/monitoring/application/follow_up.dart';
import '../features/monitoring/application/monitoring_notifier.dart';
import '../features/monitoring/data/follow_up_repository.dart';
import '../widgets/constrained_page.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_state.dart';
import '../widgets/loading_indicator.dart';

class FollowUpsScreen extends ConsumerWidget {
  const FollowUpsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tindak lanjut')),
      body: ConstrainedPage(
        child: ref.watch(followUpsProvider).when(
              loading: () => const LoadingIndicator(),
              error: (error, _) => ErrorState(
                message: monitoringError(error),
                onRetry: () => ref.invalidate(followUpsProvider),
              ),
              data: (items) => items.isEmpty
                  ? const EmptyState(
                      message:
                          'Belum ada laporan. Buat laporan dari Cek aplikasi.',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) => _ReportTile(
                        key: ValueKey(items[index].id),
                        report: items[index],
                      ),
                    ),
            ),
      ),
    );
  }
}

class _ReportTile extends ConsumerStatefulWidget {
  const _ReportTile({super.key, required this.report});
  final FollowUpReport report;

  @override
  ConsumerState<_ReportTile> createState() => _ReportTileState();
}

class _ReportTileState extends ConsumerState<_ReportTile> {
  bool _busy = false;
  String? _feedback;

  Future<void> _run(Future<String?> Function(FollowUpRepository) action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _feedback = null;
    });
    try {
      final message = await action(ref.read(followUpRepositoryProvider));
      if (mounted) setState(() => _feedback = message);
    } catch (error) {
      if (mounted) setState(() => _feedback = monitoringError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    final next = report.canUpdate ? report.status.next : null;
    return Card(
      child: ExpansionTile(
        title: Text(report.assetName),
        subtitle: Text('${report.projectName} · ${report.status.label} · '
            '${report.findings.length} temuan'),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!report.assigned) const Text('Belum ditugaskan ke akun IT.'),
          for (final finding in report.findings)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(finding),
            ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              TextButton(
                onPressed: _busy
                    ? null
                    : () => _run((repo) => repo.verification(report.id)),
                child: const Text('Cek hasil pemindaian ulang'),
              ),
              if (next != null)
                FilledButton.tonal(
                  onPressed: _busy
                      ? null
                      : () => _run((repo) async {
                            await repo.update(report.id, next);
                            if (mounted) ref.invalidate(followUpsProvider);
                            return null;
                          }),
                  child: Text(next == FollowUpStatus.inProgress
                      ? 'Mulai tangani'
                      : 'Tandai selesai'),
                ),
            ],
          ),
          if (_busy) const LinearProgressIndicator(),
          if (_feedback case final String message)
            Semantics(liveRegion: true, child: Text(message)),
        ],
      ),
    );
  }
}
