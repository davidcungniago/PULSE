import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/monitoring/application/catalog.dart';
import '../features/monitoring/application/monitoring_notifier.dart';
import '../features/monitoring/data/catalog_repository.dart';
import '../widgets/constrained_page.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_state.dart';
import '../widgets/loading_indicator.dart';

class ApplicationCatalogScreen extends ConsumerWidget {
  const ApplicationCatalogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        appBar: AppBar(
          title: const Text('Katalog aplikasi'),
          actions: [
            IconButton(
              tooltip: 'Tindak lanjut',
              icon: const Icon(Icons.flag_outlined),
              onPressed: () => context.push('/follow-ups'),
            ),
          ],
        ),
        body: ConstrainedPage(
          child: ref.watch(applicationCatalogProvider).when(
                loading: () => const LoadingIndicator(),
                error: (error, _) => ErrorState(
                  message: monitoringError(error),
                  onRetry: () => ref.invalidate(applicationCatalogProvider),
                ),
                data: (catalog) {
                  if (!catalog.canBrowse) {
                    return const EmptyState(
                      message:
                          'Akses katalog belum tersedia untuk akun ini. Hubungi tim IT.',
                    );
                  }
                  if (catalog.entries.isEmpty) {
                    return EmptyState(
                      message: catalog.canManage
                          ? 'Tambahkan aset GitHub aktif ke proyek IT untuk mengisi katalog.'
                          : 'Belum ada aplikasi yang diterbitkan oleh tim IT.',
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: catalog.entries.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) => _CatalogCard(
                      key: ValueKey(catalog.entries[index].id),
                      entry: catalog.entries[index],
                      canManage: catalog.canManage,
                    ),
                  );
                },
              ),
        ),
      );
}

class _CatalogCard extends ConsumerStatefulWidget {
  const _CatalogCard({super.key, required this.entry, required this.canManage});
  final CatalogEntry entry;
  final bool canManage;

  @override
  ConsumerState<_CatalogCard> createState() => _CatalogCardState();
}

class _CatalogCardState extends ConsumerState<_CatalogCard> {
  bool _saving = false;

  Future<void> _publish(bool value) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await ref.read(catalogRepositoryProvider).publish(widget.entry.id, value);
      if (mounted) {
        ref.invalidate(applicationCatalogProvider);
        await ref.read(applicationCatalogProvider.future);
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(monitoringError(error))),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.verified_user_outlined),
            title: Text(entry.name),
            subtitle: Text(entry.projectName),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/catalog/${entry.id}/check'),
          ),
          if (widget.canManage)
            SwitchListTile(
              value: entry.published,
              title: const Text('Tampilkan untuk karyawan'),
              onChanged: _saving ? null : _publish,
            ),
        ],
      ),
    );
  }
}
