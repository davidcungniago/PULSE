import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../monitoring/application/monitoring_notifier.dart';
import '../../../management/presentation/edit_form.dart';

import '../../../../models/project_model.dart';
import '../../../../widgets/project_monitor_card.dart';
import '../../../../services/dashboard_service.dart';

class ProjectListItem extends ConsumerWidget {
  const ProjectListItem({
    super.key,
    required this.project,
    required this.summary,
  });

  final Project project;
  final AsyncValue<DashboardData> summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = summary.valueOrNull;
    return Column(children: [
      ProjectMonitorCard(
        id: project.id,
        onTap: () => context.push('/projects/${project.id}'),
        name: project.name,
        description: project.description,
        status: data?.status,
        summary: data == null
            ? null
            : '${data.totalAssets} aset · ${data.criticalVulnerabilities} CVE kritis',
      ),
      TextButton(
          onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              builder: (_) => EditForm(
                  id: project.id,
                  name: project.name,
                  detail: project.description)),
          child: const Text('Ubah proyek')),
      if (summary.isLoading) const Text('Memuat ringkasan risiko…'),
      if (summary.hasError)
        TextButton(
            onPressed: () => ref.invalidate(dashboardProvider(project.id)),
            child: const Text('Ringkasan gagal dimuat. Coba lagi')),
    ]);
  }
}
