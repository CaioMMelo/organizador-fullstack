import 'package:material_ui/material_ui.dart';
import 'package:organize_se/app/theme.dart';
import 'package:organize_se/core/constants/app_constants.dart';
import 'package:organize_se/core/utils/date_formatter.dart';
import 'package:organize_se/features/home/dasboard_card.dart';
import 'package:organize_se/features/tasks/models/task_model.dart';
import 'package:organize_se/features/tasks/repositories/task_repository.dart';
import 'package:organize_se/features/tasks/view_models/tasks_view_model.dart';
import 'package:organize_se/features/tasks/widgets/import_json_modal.dart';
import 'package:organize_se/shared/widgets/quick_access_card.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.repository,
  });

  final TaskRepository repository;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final TasksViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = TasksViewModel(repository: widget.repository);
    _viewModel.loadDashboard();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _openImportModal() async {
    final result = await showDialog<ImportTasksResult>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ImportJsonModal(onSubmit: _viewModel.importTasks),
    );

    if (result != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${result.importedCount} tarefa(s) importada(s) para "${result.planName}" (${result.owner}).',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppConstants.appTitle,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              AppConstants.appSubtitle,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Atualizar',
            onPressed: _viewModel.loadDashboard,
            icon: const Icon(Icons.refresh),
          ),
          const SizedBox(width: 4),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: FilledButton.icon(
              key: const Key('open_import_json_button'),
              onPressed: _openImportModal,
              icon: const Icon(Icons.upload_file_outlined),
              label: const Text('Importar JSON'),
            ),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) {
          if (_viewModel.isLoading && _viewModel.tasks.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          final filteredTasks = _viewModel.filteredTasks;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1040),
              child: RefreshIndicator(
                onRefresh: _viewModel.loadDashboard,
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    if (_viewModel.errorMessage != null) ...[
                      _ErrorBanner(
                        message: _viewModel.errorMessage!,
                        onRetry: _viewModel.loadDashboard,
                      ),
                      const SizedBox(height: 16),
                    ],
                    DashboardCard(summary: _viewModel.summary),
                    const SizedBox(height: 20),
                    if (_viewModel.summary.byOwner.isNotEmpty) ...[
                      Text(
                        'Progresso da Dupla',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: _viewModel.summary.byOwner
                            .map(
                              (ownerSummary) => QuickAccessCard(
                                ownerProgress: ownerSummary,
                                isSelected:
                                    _viewModel.selectedOwner?.toLowerCase() ==
                                        ownerSummary.owner.toLowerCase(),
                                onTap: () =>
                                    _viewModel.selectOwner(ownerSummary.owner),
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 24),
                    ],
                    _TasksHeaderAndFilters(
                      viewModel: _viewModel,
                      visibleCount: filteredTasks.length,
                    ),
                    const SizedBox(height: 12),
                    if (filteredTasks.isEmpty)
                      _EmptyTasksCard(
                        hasAnyTasks: _viewModel.tasks.isNotEmpty,
                        onImport: _openImportModal,
                        onClearFilters: _viewModel.clearFilters,
                      )
                    else
                      ...filteredTasks.map(
                        (task) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _TaskCard(
                            task: task,
                            onCycleStatus: () => _viewModel.cycleTaskStatus(task),
                            onDelete: () => _viewModel.deleteTask(task.id),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: theme.colorScheme.error),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onErrorContainer,
              ),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: const Text('Tentar novamente'),
          ),
        ],
      ),
    );
  }
}

class _TasksHeaderAndFilters extends StatelessWidget {
  const _TasksHeaderAndFilters({
    required this.viewModel,
    required this.visibleCount,
  });

  final TasksViewModel viewModel;
  final int visibleCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasFilters = viewModel.selectedOwner != null ||
        viewModel.selectedWeek != null ||
        viewModel.selectedStatus != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Tarefas ($visibleCount)',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (hasFilters)
              TextButton.icon(
                onPressed: viewModel.clearFilters,
                icon: const Icon(Icons.filter_alt_off, size: 18),
                label: const Text('Limpar filtros'),
              ),
          ],
        ),
        if (viewModel.tasks.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ...viewModel.availableWeeks.map(
                (week) => FilterChip(
                  label: Text('Semana $week'),
                  selected: viewModel.selectedWeek == week,
                  onSelected: (_) => viewModel.selectWeek(week),
                ),
              ),
              ...TaskStatus.values.map(
                (status) => FilterChip(
                  label: Text(status.label),
                  selected: viewModel.selectedStatus == status,
                  onSelected: (_) => viewModel.selectStatus(status),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _EmptyTasksCard extends StatelessWidget {
  const _EmptyTasksCard({
    required this.hasAnyTasks,
    required this.onImport,
    required this.onClearFilters,
  });

  final bool hasAnyTasks;
  final VoidCallback onImport;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
        child: Column(
          children: [
            Icon(
              hasAnyTasks ? Icons.filter_list_off : Icons.rocket_launch_outlined,
              size: 40,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              hasAnyTasks
                  ? 'Nenhuma tarefa corresponde aos filtros selecionados.'
                  : 'Nenhuma tarefa cadastrada ainda.',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              hasAnyTasks
                  ? 'Limpe os filtros para visualizar todas as tarefas da dupla.'
                  : 'Clique em "Importar JSON" para carregar o cronograma da dupla em segundos.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: hasAnyTasks ? onClearFilters : onImport,
              icon: Icon(hasAnyTasks ? Icons.clear_all : Icons.upload_file),
              label: Text(hasAnyTasks ? 'Limpar filtros' : 'Importar JSON'),
            ),
          ],
        ),
      ),
    );
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({
    required this.task,
    required this.onCycleStatus,
    required this.onDelete,
  });

  final TaskItem task;
  final VoidCallback onCycleStatus;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isCompleted = task.status == TaskStatus.completed;

    final statusColor = switch (task.status) {
      TaskStatus.pending => theme.colorScheme.secondary,
      TaskStatus.inProgress => AppTheme.googleAmber,
      TaskStatus.completed => AppTheme.googleGreen,
    };

    final statusIcon = switch (task.status) {
      TaskStatus.pending => Icons.radio_button_unchecked,
      TaskStatus.inProgress => Icons.timelapse_rounded,
      TaskStatus.completed => Icons.check_circle,
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconButton(
              key: Key('task_status_btn_${task.id}'),
              tooltip: 'Alternar status (${task.status.label})',
              onPressed: onCycleStatus,
              icon: Icon(statusIcon, color: statusColor),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      decoration: isCompleted ? TextDecoration.lineThrough : null,
                      color: isCompleted
                          ? theme.colorScheme.onSurfaceVariant
                          : theme.colorScheme.onSurface,
                    ),
                  ),
                  if (task.description.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      task.description,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _InfoTag(
                        label: task.owner,
                        color: AppTheme.googleBlue,
                      ),
                      _InfoTag(
                        label: 'Semana ${task.week}',
                        color: theme.colorScheme.primary,
                      ),
                      _InfoTag(
                        label: task.category,
                        color: theme.colorScheme.tertiary,
                      ),
                      _InfoTag(
                        label: task.status.label,
                        color: statusColor,
                      ),
                      _InfoTag(
                        label: DateFormatter.formatIsoDate(task.dueDate),
                        color: theme.colorScheme.secondary,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Excluir tarefa',
              onPressed: onDelete,
              icon: Icon(
                Icons.delete_outline,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoTag extends StatelessWidget {
  const _InfoTag({
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}
