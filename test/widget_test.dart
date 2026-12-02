import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:organize_se/app/app.dart';
import 'package:organize_se/features/tasks/models/task_model.dart';
import 'package:organize_se/features/tasks/repositories/task_repository.dart';

class FakeTaskRepository implements TaskRepository {
  FakeTaskRepository({List<TaskItem>? initialTasks})
      : _tasks = List<TaskItem>.from(initialTasks ?? const []);

  final List<TaskItem> _tasks;
  int _nextId = 100;
  int importCallCount = 0;

  @override
  Future<List<TaskItem>> fetchTasks() async => List<TaskItem>.from(_tasks);

  @override
  Future<TasksSummary> fetchSummary() async {
    final overall = _bucket(_tasks);

    final weekMap = <int, List<TaskItem>>{};
    final ownerMap = <String, List<TaskItem>>{};
    for (final t in _tasks) {
      weekMap.putIfAbsent(t.week, () => []).add(t);
      ownerMap.putIfAbsent(t.owner.toLowerCase(), () => []).add(t);
    }

    final byWeek = (weekMap.entries.toList()..sort((a, b) => a.key.compareTo(b.key)))
        .map((e) => WeekProgress(week: e.key, progress: _bucket(e.value)))
        .toList();

    final byOwner = ownerMap.values.map((ownerTasks) {
      final ownerWeekMap = <int, List<TaskItem>>{};
      for (final t in ownerTasks) {
        ownerWeekMap.putIfAbsent(t.week, () => []).add(t);
      }
      final ownerWeeks = (ownerWeekMap.entries.toList()
            ..sort((a, b) => a.key.compareTo(b.key)))
          .map((e) => WeekProgress(week: e.key, progress: _bucket(e.value)))
          .toList();
      return OwnerProgress(
        owner: ownerTasks.first.owner,
        progress: _bucket(ownerTasks),
        byWeek: ownerWeeks,
      );
    }).toList()
      ..sort((a, b) => a.owner.compareTo(b.owner));

    return TasksSummary(overall: overall, byWeek: byWeek, byOwner: byOwner);
  }

  @override
  Future<ImportTasksResult> importTasks(ImportTasksPayload payload) async {
    importCallCount += 1;
    final created = <TaskItem>[];
    for (final item in payload.tasks) {
      final task = TaskItem(
        id: _nextId++,
        planId: 1,
        owner: payload.owner,
        planName: payload.planName,
        title: item.title,
        description: item.description,
        week: item.week,
        category: item.category,
        status: item.status,
        dueDate: item.dueDate,
      );
      _tasks.add(task);
      created.add(task);
    }

    return ImportTasksResult(
      planId: 1,
      owner: payload.owner,
      planName: payload.planName,
      importedCount: created.length,
      tasks: created,
    );
  }

  @override
  Future<TaskItem> updateTaskStatus(int id, TaskStatus status) async {
    final idx = _tasks.indexWhere((t) => t.id == id);
    final updated = _tasks[idx].copyWith(status: status);
    _tasks[idx] = updated;
    return updated;
  }

  @override
  Future<void> deleteTask(int id) async {
    _tasks.removeWhere((t) => t.id == id);
  }

  ProgressBucket _bucket(List<TaskItem> items) {
    final total = items.length;
    final completed = items.where((t) => t.status == TaskStatus.completed).length;
    final inProgress =
        items.where((t) => t.status == TaskStatus.inProgress).length;
    final pending = items.where((t) => t.status == TaskStatus.pending).length;
    final percentage = total == 0 ? 0 : ((completed / total) * 100).round();
    return ProgressBucket(
      total: total,
      completed: completed,
      inProgress: inProgress,
      pending: pending,
      percentage: percentage,
    );
  }
}

void main() {
  testWidgets('renders shared accountability dashboard and cycles task status',
      (WidgetTester tester) async {
    final repo = FakeTaskRepository(
      initialTasks: const [
        TaskItem(
          id: 1,
          owner: 'caio',
          title: 'Estudar Gemini Function Calling',
          description: 'Ler docs oficiais',
          week: 1,
          category: 'estudo',
          status: TaskStatus.pending,
          dueDate: '2026-12-08',
        ),
        TaskItem(
          id: 2,
          owner: 'dupla',
          title: 'Revisar schema PostgreSQL',
          description: 'Conferir índices',
          week: 1,
          category: 'backend',
          status: TaskStatus.completed,
          dueDate: '2026-12-09',
        ),
      ],
    );

    await tester.pumpWidget(OrganizeSeApp(repository: repo));
    await tester.pumpAndSettle();

    expect(find.text('Progresso Geral da Dupla'), findsOneWidget);
    expect(find.text('50% concluído'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Estudar Gemini Function Calling'),
      200,
    );
    expect(find.text('Estudar Gemini Function Calling'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Revisar schema PostgreSQL'),
      200,
    );
    expect(find.text('Revisar schema PostgreSQL'), findsOneWidget);

    // Cycle task #1 from pending -> in_progress -> completed
    await tester.scrollUntilVisible(
      find.byKey(const Key('task_status_btn_1')),
      200,
    );
    await tester.tap(find.byKey(const Key('task_status_btn_1')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('50% concluído'),
      -200,
    );
    expect(find.text('50% concluído'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const Key('task_status_btn_1')),
      200,
    );
    await tester.tap(find.byKey(const Key('task_status_btn_1')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('100% concluído'),
      -200,
    );
    expect(find.text('100% concluído'), findsOneWidget);
  });

  testWidgets('Importar JSON modal validates live and imports valid PRD batch',
      (WidgetTester tester) async {
    final repo = FakeTaskRepository();

    await tester.pumpWidget(OrganizeSeApp(repository: repo));
    await tester.pumpAndSettle();

    // Open modal
    await tester.tap(find.byKey(const Key('open_import_json_button')));
    await tester.pumpAndSettle();

    expect(find.text('Importar Plano via JSON'), findsOneWidget);

    // Confirm button starts disabled
    FilledButton confirmBtn = tester.widget<FilledButton>(
      find.byKey(const Key('confirm_import_button')),
    );
    expect(confirmBtn.onPressed, isNull);

    // Enter invalid JSON
    await tester.enterText(
      find.byKey(const Key('import_json_textfield')),
      '{"owner": "caio", "tasks": []}',
    );
    await tester.pump();

    expect(find.textContaining('Corrija os erros antes de importar'), findsOneWidget);
    confirmBtn = tester.widget<FilledButton>(
      find.byKey(const Key('confirm_import_button')),
    );
    expect(confirmBtn.onPressed, isNull);

    // Enter valid PRD JSON
    const validPayload = '''
{
  "owner": "caio",
  "plan_name": "Plano Embaixador Google - Mês 1",
  "tasks": [
    {
      "title": "Concluir módulo Introduction to Generative AI",
      "description": "Google Cloud Skills Boost - gerar badge oficial",
      "week": 1,
      "category": "estudo",
      "status": "pending",
      "due_date": "2026-12-08"
    }
  ]
}
''';
    await tester.enterText(
      find.byKey(const Key('import_json_textfield')),
      validPayload,
    );
    await tester.pump();

    expect(find.text('1 tarefa(s) pronta(s) para importar'), findsOneWidget);
    confirmBtn = tester.widget<FilledButton>(
      find.byKey(const Key('confirm_import_button')),
    );
    expect(confirmBtn.onPressed, isNotNull);

    // Submit import
    await tester.tap(find.byKey(const Key('confirm_import_button')));
    await tester.pumpAndSettle();

    expect(repo.importCallCount, 1);
    expect(
      find.text(
        '1 tarefa(s) importada(s) para "Plano Embaixador Google - Mês 1" (caio).',
      ),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text('Concluir módulo Introduction to Generative AI'),
      200,
    );
    expect(
      find.text('Concluir módulo Introduction to Generative AI'),
      findsOneWidget,
    );
  });
}
