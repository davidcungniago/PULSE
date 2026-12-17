import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/monitoring/application/monitoring_notifier.dart';
import '../features/project_management/application/project_list_notifier.dart';
import '../models/security_findings.dart';
import '../theme/pulse_typography.dart';
import '../widgets/constrained_page.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_state.dart';
import '../widgets/loading_indicator.dart';
import '../widgets/severity_badge.dart';

class SecurityFindingsScreen extends ConsumerStatefulWidget {
  const SecurityFindingsScreen({super.key});

  @override
  ConsumerState<SecurityFindingsScreen> createState() =>
      _SecurityFindingsScreenState();
}

class _SecurityFindingsScreenState
    extends ConsumerState<SecurityFindingsScreen> {
  String _projectId = '';

  @override
  Widget build(BuildContext context) {
    final findings = ref.watch(securityFindingsProvider);
    void retry() {
      if (ref.read(projectListProvider).hasError) {
        ref.invalidate(projectListProvider);
      }
      ref.invalidate(securityFindingsProvider);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Temuan keamanan')),
      body: ConstrainedPage(
        child: findings.when(
          loading: () => const LoadingIndicator(),
          error: (error, _) =>
              ErrorState(message: monitoringError(error), onRetry: retry),
          data: (data) {
            if (data.scannedAssets == 0 && data.unavailableResults > 0) {
              return ErrorState(
                message: 'Hasil pemindaian belum dapat dimuat.',
                onRetry: retry,
              );
            }
            final selected =
                data.projects.any((project) => project.id == _projectId)
                    ? _projectId
                    : '';
            final visible = data.items
                .where(
                    (item) => selected.isEmpty || item.project.id == selected)
                .toList();
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: 1 + (visible.isEmpty ? 1 : visible.length),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Pemindaian terbaru tiap aset',
                          style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 8),
                      Text('${visible.length} komponen dengan temuan'),
                      if (data.projects.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        InputDecorator(
                          decoration:
                              const InputDecoration(labelText: 'Proyek'),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: selected,
                              isExpanded: true,
                              items: [
                                const DropdownMenuItem(
                                  value: '',
                                  child: Text('Semua proyek'),
                                ),
                                for (final project in data.projects)
                                  DropdownMenuItem(
                                    value: project.id,
                                    child: Text(project.name,
                                        overflow: TextOverflow.ellipsis),
                                  ),
                              ],
                              onChanged: (id) => setState(() {
                                _projectId = id ?? '';
                              }),
                            ),
                          ),
                        ),
                      ],
                      if (data.unavailableResults > 0)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.info_outline),
                          title: const Text(
                              'Sebagian hasil pemindaian belum tersedia.'),
                          subtitle: TextButton(
                            onPressed: retry,
                            child: const Text('Coba lagi'),
                          ),
                        ),
                      const SizedBox(height: 16),
                    ],
                  );
                }
                if (visible.isEmpty) {
                  return EmptyState(
                    message: data.unavailableResults > 0
                        ? 'Tidak ada temuan pada hasil yang berhasil dimuat.'
                        : data.scannedAssets == 0
                            ? 'Pindai aset untuk melihat temuan keamanan.'
                            : 'Tidak ada temuan untuk pilihan ini.',
                  );
                }
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _FindingCard(finding: visible[index - 1]),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _FindingCard extends StatelessWidget {
  const _FindingCard({required this.finding});
  final SecurityFinding finding;

  @override
  Widget build(BuildContext context) {
    final component = finding.component;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${component.name}@${component.version}',
                style: PulseTypography.mono),
            const SizedBox(height: 8),
            SeverityBadge(severity: component.severity),
            const SizedBox(height: 8),
            Text('${finding.project.name} · ${finding.assetName}'),
            Text(component.cveIds.join(', '),
                style: PulseTypography.mono,
                maxLines: 2,
                overflow: TextOverflow.ellipsis),
            TextButton.icon(
              onPressed: () => context.push(
                  '/projects/${finding.project.id}/scan-results/${finding.assetId}'),
              icon: const Icon(Icons.arrow_outward),
              label: const Text('Buka hasil pemindaian'),
            ),
          ],
        ),
      ),
    );
  }
}
