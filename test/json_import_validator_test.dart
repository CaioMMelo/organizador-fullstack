import 'package:flutter_test/flutter_test.dart';
import 'package:organize_se/core/utils/validators.dart';
import 'package:organize_se/features/tasks/models/task_model.dart';

void main() {
  group('JsonImportValidator', () {
    test('accepts valid PRD JSON contract and builds typed payload', () {
      const jsonStr = '''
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
          },
          {
            "title": "Post FinFlow #1",
            "week": 2,
            "category": "portfolio",
            "due_date": "2026-12-15"
          }
        ]
      }
      ''';

      final result = JsonImportValidator.validate(jsonStr);

      expect(result.isValid, isTrue);
      expect(result.errors, isEmpty);
      expect(result.taskCount, 2);
      expect(result.owner, 'caio');
      expect(result.planName, 'Plano Embaixador Google - Mês 1');
      expect(result.weeks, [1, 2]);
      expect(result.payload, isNotNull);
      expect(result.payload!.tasks[1].status, TaskStatus.pending);
      expect(result.payload!.tasks[1].description, '');
    });

    test('rejects malformed JSON syntax', () {
      final result = JsonImportValidator.validate('{invalid json');
      expect(result.isValid, isFalse);
      expect(result.errors.first, contains('JSON inválido'));
    });

    test('rejects missing owner, empty tasks, and invalid item fields', () {
      const invalidJson = '''
      {
        "owner": "",
        "plan_name": "",
        "tasks": [
          {
            "title": "",
            "week": 0,
            "category": "",
            "status": "done",
            "due_date": "2026-02-30"
          }
        ]
      }
      ''';

      final result = JsonImportValidator.validate(invalidJson);

      expect(result.isValid, isFalse);
      expect(result.payload, isNull);
      expect(result.errors.any((e) => e.contains('owner:')), isTrue);
      expect(result.errors.any((e) => e.contains('plan_name:')), isTrue);
      expect(result.errors.any((e) => e.contains('Item #1 • title:')), isTrue);
      expect(result.errors.any((e) => e.contains('Item #1 • week:')), isTrue);
      expect(result.errors.any((e) => e.contains('Item #1 • category:')), isTrue);
      expect(result.errors.any((e) => e.contains('Item #1 • status:')), isTrue);
      expect(result.errors.any((e) => e.contains('Item #1 • due_date:')), isTrue);
    });

    test('rejects empty tasks list', () {
      const emptyTasksJson = '''
      {
        "owner": "caio",
        "plan_name": "Plano",
        "tasks": []
      }
      ''';

      final result = JsonImportValidator.validate(emptyTasksJson);
      expect(result.isValid, isFalse);
      expect(result.errors.any((e) => e.contains('pelo menos 1 tarefa')), isTrue);
    });
  });
}
