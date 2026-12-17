import 'package:flutter/material.dart';
import '../../../widgets/constrained_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../widgets/empty_state.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/loading_indicator.dart';
import '../../../theme/pulse_dimensions.dart';
import '../application/create_project_notifier.dart';
import '../application/project_list_notifier.dart';
import 'widgets/create_project_form.dart';
import 'widgets/project_list_item.dart';

class ProjectListScreen extends ConsumerWidget {
  const ProjectListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
                ? EmptyState(
                    message:
                        'Belum ada proyek. Buat proyek pertama untuk mulai memantau.',
                    actionLabel: 'Buat proyek',
                    onAction: () => _openCreateProjectForm(context, ref),
                  )
                : LayoutBuilder(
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
                          Text('Proyek Anda',
                              style: Theme.of(context).textTheme.titleLarge),
                          const SizedBox(height: 8),
                          Text('${items.length} proyek dipantau'),
                          const SizedBox(height: 24),
                          Wrap(
                            spacing: gap,
                            runSpacing: gap,
                            children: [
                              for (final project in items)
                                SizedBox(
                                  width: width,
                                  child: ProjectListItem(project: project),
                                ),
                            ],
                          ),
                        ],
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
