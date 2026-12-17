import 'package:flutter/material.dart';
import '../../../widgets/constrained_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../widgets/empty_state.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/loading_indicator.dart';
import '../../../theme/pulse_dimensions.dart';
import '../../../widgets/status_badge.dart';
import '../../monitoring/application/monitoring_notifier.dart';
import '../application/create_project_notifier.dart';
import '../application/project_list_notifier.dart';
import 'widgets/create_project_form.dart';
import 'widgets/project_list_item.dart';
import 'widgets/project_risk_overview.dart';

class ProjectListScreen extends ConsumerStatefulWidget {
  const ProjectListScreen({super.key});

  @override
  ConsumerState<ProjectListScreen> createState() => _ProjectListScreenState();
}

class _ProjectListScreenState extends ConsumerState<ProjectListScreen> {
  RiskStatus? _selectedRisk;

  @override
  Widget build(BuildContext context) {
    final projects = ref.watch(projectListProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Pusat pemantauan'), actions: [
        IconButton(
            onPressed: () => context.push('/watchlist'),
            icon: const Icon(Icons.radar),
            tooltip: 'Radar'),
        IconButton(
            onPressed: () => context.push('/profile'),
            icon: const Icon(Icons.person_outline),
            tooltip: 'Profil')
      ]),
      floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _openCreateProjectForm(context, ref),
          icon: const Icon(Icons.add),
          label: const Text('Buat proyek')),
      body: ConstrainedPage(
          maxWidth: PulseDimensions.workspaceWidth,
          child: projects.when(
            loading: () => const LoadingIndicator(),
            error: (_, __) => ErrorState(
              message: 'Proyek tidak dapat dimuat.',
              onRetry: () => ref.read(projectListProvider.notifier).refresh(),
            ),
            data: (items) => items.isEmpty
                ? ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                    children: [
                      const ProjectRiskOverview(
                        total: 0,
                        counts: {},
                        selected: null,
                        onSelected: null,
                      ),
                      const SizedBox(height: 24),
                      EmptyState(
                        message:
                            'Belum ada proyek. Buat proyek pertama untuk mulai memantau.',
                        actionLabel: 'Buat proyek',
                        onAction: () => _openCreateProjectForm(context, ref),
                      ),
                    ],
                  )
                : Consumer(
                    builder: (context, ref, _) {
                      final entries = [
                        for (final project in items)
                          (
                            project: project,
                            summary: ref.watch(dashboardProvider(project.id)),
                          ),
                      ];
                      final counts = <RiskStatus, int>{};
                      for (final entry in entries) {
                        final status = entry.summary.valueOrNull?.status;
                        if (status != null) {
                          counts.update(status, (count) => count + 1,
                              ifAbsent: () => 1);
                        }
                      }
                      final visible = entries.where((entry) =>
                          _selectedRisk == null ||
                          entry.summary.valueOrNull?.status == _selectedRisk);
                      return LayoutBuilder(
                        builder: (context, constraints) {
                          final columns = constraints.maxWidth >=
                                  PulseDimensions.splitBreakpoint
                              ? 2
                              : 1;
                          const gap = 16.0;
                          final width =
                              (constraints.maxWidth - gap * (columns + 1)) /
                                  columns;
                          return ListView(
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                            children: [
                              ProjectRiskOverview(
                                total: entries.length,
                                counts: counts,
                                selected: _selectedRisk,
                                onSelected: (status) =>
                                    setState(() => _selectedRisk = status),
                              ),
                              const SizedBox(height: 24),
                              Text('Proyek Anda',
                                  style:
                                      Theme.of(context).textTheme.titleLarge),
                              const SizedBox(height: 12),
                              if (visible.isEmpty)
                                EmptyState(
                                  message:
                                      'Belum ada proyek dengan status ini.',
                                  actionLabel: 'Lihat semua proyek',
                                  onAction: () =>
                                      setState(() => _selectedRisk = null),
                                ),
                              Wrap(
                                spacing: gap,
                                runSpacing: gap,
                                children: [
                                  for (final entry in visible)
                                    SizedBox(
                                      width: width,
                                      child: ProjectListItem(
                                        project: entry.project,
                                        summary: entry.summary,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          );
                        },
                      );
                    },
                  ),
          )),
    );
  }

  Future<void> _openCreateProjectForm(BuildContext context, WidgetRef ref) {
    ref.read(createProjectProvider.notifier).reset();
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const CreateProjectForm(),
    );
  }
}
