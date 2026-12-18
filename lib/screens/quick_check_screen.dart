import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/asset_management/application/asset_list_notifier.dart';
import '../features/monitoring/application/monitoring_notifier.dart';
import '../features/monitoring/application/catalog.dart';
import '../features/monitoring/application/follow_up.dart';
import '../features/monitoring/application/quick_check.dart';
import '../features/project_management/application/project_list_notifier.dart';
import '../models/date_time_utils.dart';
import '../theme/pulse_colors.dart';
import '../widgets/constrained_page.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_state.dart';
import '../widgets/loading_indicator.dart';
import '../widgets/primary_button.dart';
import '../widgets/pulse_heartbeat.dart';
import '../widgets/status_badge.dart';

class QuickCheckScreen extends ConsumerStatefulWidget {
  const QuickCheckScreen({super.key, this.catalogAssetId});

  final String? catalogAssetId;

  @override
  ConsumerState<QuickCheckScreen> createState() => _QuickCheckScreenState();
}

typedef _CheckTarget = ({
  String id,
  String name,
  String projectId,
  String projectName,
  DateTime? lastScannedAt,
});

class _QuickCheckScreenState extends ConsumerState<QuickCheckScreen> {
  String? _projectId;
  String? _assetId;
  bool _submitting = false;

  Future<void> _scan(String assetId) async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      await ref.read(scanActionProvider(assetId).notifier).scanOne(assetId);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalogAssetId = widget.catalogAssetId;
    if (catalogAssetId != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Cek aplikasi katalog'), actions: [
          IconButton(
            tooltip: 'Tindak lanjut',
            onPressed: () => context.push('/follow-ups'),
            icon: const Icon(Icons.flag_outlined),
          ),
        ]),
        body: ConstrainedPage(
          child: ref.watch(applicationCatalogProvider).when(
                loading: () => const LoadingIndicator(),
                error: (error, _) => ErrorState(
                  message: monitoringError(error),
                  onRetry: () => ref.invalidate(applicationCatalogProvider),
                ),
                data: (catalog) {
                  final entry = catalog.entries
                      .where((item) => item.id == catalogAssetId)
                      .firstOrNull;
                  if (entry == null) {
                    return const EmptyState(
                      message: 'Aplikasi ini tidak tersedia di katalog.',
                    );
                  }
                  return ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.verified_user_outlined),
                          title: Text(entry.name),
                          subtitle: Text(entry.lastScannedAt == null
                              ? 'Belum pernah diperiksa'
                              : 'Terakhir diperiksa ${relativeTimeLabel(entry.lastScannedAt!)}'),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _CheckPanel(
                        target: (
                          id: entry.id,
                          name: entry.name,
                          projectId: entry.projectId,
                          projectName: entry.projectName,
                          lastScannedAt: entry.lastScannedAt,
                        ),
                        onScan: () => _scan(entry.id),
                      ),
                    ],
                  );
                },
              ),
        ),
      );
    }
    final projects = ref.watch(projectListProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Cek aplikasi'), actions: [
        IconButton(
          tooltip: 'Tindak lanjut',
          onPressed: () => context.push('/follow-ups'),
          icon: const Icon(Icons.flag_outlined),
        ),
      ]),
      body: ConstrainedPage(
        child: projects.when(
          loading: () => const LoadingIndicator(),
          error: (_, __) => ErrorState(
            message: 'Daftar proyek tidak dapat dimuat.',
            onRetry: () => ref.invalidate(projectListProvider),
          ),
          data: (items) {
            if (items.isEmpty) {
              return const EmptyState(
                message:
                    'Belum ada proyek. Minta tim IT menyiapkan aplikasi untuk diperiksa.',
              );
            }
            final project = items.firstWhere(
              (item) => item.id == _projectId,
              orElse: () => items.first,
            );
            final assets = ref.watch(quickCheckAssetsProvider(project.id));
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        PulseHeartbeat(
                          color: PulseColors.of(context)
                              .riskText(RiskStatus.healthy),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Cek keamanan aplikasi',
                                  style:
                                      Theme.of(context).textTheme.titleLarge),
                              const Text(
                                  'Pilih aplikasi yang ingin kamu periksa, lalu jalankan pemindaian.'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _Picker(
                  label: 'Proyek',
                  current: project.id,
                  options: {
                    for (final item in items) item.id: item.name,
                  },
                  onChanged: _submitting
                      ? null
                      : (id) => setState(() {
                            _projectId = id;
                            _assetId = null;
                          }),
                ),
                const SizedBox(height: 12),
                assets.when(
                  loading: () => const Padding(
                      padding: EdgeInsets.all(24), child: LoadingIndicator()),
                  error: (_, __) => ErrorState(
                    message: 'Daftar aplikasi tidak dapat dimuat.',
                    onRetry: () =>
                        ref.invalidate(assetListProvider(project.id)),
                  ),
                  data: (items) {
                    if (items.isEmpty) {
                      return const EmptyState(
                        message:
                            'Belum ada aplikasi GitHub aktif di proyek ini. Minta tim IT menyiapkannya.',
                      );
                    }
                    final asset = items.firstWhere(
                      (item) => item.id == _assetId,
                      orElse: () => items.first,
                    );
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Picker(
                          label: 'Aplikasi',
                          current: asset.id,
                          options: {
                            for (final item in items) item.id: item.name
                          },
                          onChanged: _submitting
                              ? null
                              : (id) => setState(() => _assetId = id),
                        ),
                        const SizedBox(height: 8),
                        Text(asset.lastScannedAt == null
                            ? 'Belum pernah diperiksa'
                            : 'Terakhir diperiksa ${relativeTimeLabel(asset.lastScannedAt!)}'),
                        const SizedBox(height: 16),
                        _CheckPanel(
                          target: (
                            id: asset.id,
                            name: asset.name,
                            projectId: project.id,
                            projectName: project.name,
                            lastScannedAt: asset.lastScannedAt,
                          ),
                          onScan: () => _scan(asset.id),
                        ),
                      ],
                    );
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Picker extends StatelessWidget {
  const _Picker({
    required this.label,
    required this.current,
    required this.options,
    required this.onChanged,
  });

  final String label;
  final String current;
  final Map<String, String> options;
  final ValueChanged<String?>? onChanged;

  @override
  Widget build(BuildContext context) => InputDecorator(
        decoration: InputDecoration(labelText: label),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            isExpanded: true,
            value: current,
            onChanged: onChanged,
            items: [
              for (final option in options.entries)
                DropdownMenuItem(
                  value: option.key,
                  child: Text(option.value, overflow: TextOverflow.ellipsis),
                ),
            ],
          ),
        ),
      );
}

class _CheckPanel extends ConsumerWidget {
  const _CheckPanel({
    required this.target,
    required this.onScan,
  });

  final _CheckTarget target;
  final VoidCallback onScan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final action = ref.watch(scanActionProvider(target.id));
    final detail = ref.watch(scanDetailProvider(target.id));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PrimaryButton(
          label: action.isLoading
              ? 'Sedang memindai…'
              : action.hasError
                  ? 'Coba pindai lagi'
                  : 'Pindai sekarang',
          icon: Icons.radar,
          isLoading: action.isLoading,
          onPressed: onScan,
        ),
        const SizedBox(height: 12),
        if (action.isLoading)
          Semantics(
            liveRegion: true,
            child: const Text('Menunggu hasil pemeriksaan aplikasi.'),
          )
        else if (action.hasError)
          Semantics(
            liveRegion: true,
            child: ListTile(
              leading: const Icon(Icons.error_outline),
              title: const Text('Pemeriksaan gagal'),
              subtitle: Text('${action.error}'),
            ),
          )
        else
          detail.when(
            skipLoadingOnRefresh: false,
            loading: () => const LoadingIndicator(),
            error: (error, _) => ErrorState(
              message: monitoringError(error),
              onRetry: () => ref.invalidate(scanDetailProvider(target.id)),
            ),
            data: (scan) => scan == null
                ? const SizedBox.shrink()
                : _ResultCard(
                    target: target,
                    result: QuickCheckResult(scan),
                    scanId: scan.id,
                  ),
          ),
      ],
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.target,
    required this.result,
    required this.scanId,
  });

  final _CheckTarget target;
  final QuickCheckResult result;
  final String? scanId;

  @override
  Widget build(BuildContext context) {
    final (title, message, icon, status) = switch (result) {
      QuickCheckResult(checked: 0) => (
          'Tidak ada paket yang bisa diperiksa',
          'Minta tim IT memeriksa daftar paket aplikasi ini.',
          Icons.info_outline,
          RiskStatus.notScanned,
        ),
      QuickCheckResult(affected: 0) => (
          'Tidak ada temuan',
          'Tidak ada kerentanan yang diketahui pada ${result.checked} paket yang diperiksa.',
          Icons.check_circle_outline,
          RiskStatus.healthy,
        ),
      _ => (
          'Perlu ditinjau IT',
          '${result.affected} dari ${result.checked} paket yang diperiksa punya temuan. Bagikan ringkasan ke tim IT.',
          Icons.warning_amber,
          RiskStatus.warning,
        ),
    };
    final colors = PulseColors.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              liveRegion: true,
              child: Row(
                children: [
                  Icon(icon, color: colors.riskText(status)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(title,
                        style: Theme.of(context).textTheme.titleLarge),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(message),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                if (result.affected > 0 && scanId != null)
                  _ReportButton(
                    key: ValueKey(scanId),
                    assetId: target.id,
                    scanId: scanId!,
                  ),
                if (result.affected > 0)
                  TextButton.icon(
                    icon: const Icon(Icons.copy_outlined),
                    label: const Text('Salin ringkasan untuk IT'),
                    onPressed: () async {
                      final time = target.lastScannedAt;
                      final date = time == null
                          ? ''
                          : '\nDiperiksa: ${time.toLocal().toIso8601String()}';
                      var feedback = 'Ringkasan disalin.';
                      try {
                        await Clipboard.setData(ClipboardData(
                            text:
                                '$title\n${target.projectName} · ${target.name}'
                                '$date\n$message'));
                      } on PlatformException {
                        feedback = 'Ringkasan gagal disalin. Coba lagi.';
                      }
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(feedback)),
                      );
                    },
                  ),
                TextButton(
                  onPressed: () => context.push(
                      '/projects/${target.projectId}/scan-results/${target.id}'),
                  child: const Text('Lihat detail pemindaian'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportButton extends ConsumerStatefulWidget {
  const _ReportButton({super.key, required this.assetId, required this.scanId});
  final String assetId;
  final String scanId;

  @override
  ConsumerState<_ReportButton> createState() => _ReportButtonState();
}

class _ReportButtonState extends ConsumerState<_ReportButton> {
  bool _sending = false;

  Future<void> _report() async {
    if (_sending) return;
    setState(() => _sending = true);
    try {
      final result = await ref
          .read(followUpRepositoryProvider)
          .submit(widget.assetId, widget.scanId);
      if (!mounted) return;
      ref.invalidate(followUpsProvider);
      final message = !result.created
          ? 'Temuan ini sudah dilaporkan.'
          : result.assigned
              ? 'Laporan masuk ke antrean peninjau IT.'
              : 'Laporan tersimpan. Akun peninjau IT belum diatur.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(message),
        action: SnackBarAction(
          label: 'Lihat laporan',
          onPressed: () {
            if (mounted) context.push('/follow-ups');
          },
        ),
      ));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(monitoringError(error))),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => PrimaryButton(
        label: _sending ? 'Menyimpan laporan…' : 'Laporkan ke IT',
        icon: Icons.flag_outlined,
        isLoading: _sending,
        onPressed: _report,
      );
}
