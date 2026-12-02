import 'dart:convert';

import 'package:organize_se/features/tasks/models/task_model.dart';

class JsonImportValidationResult {
  const JsonImportValidationResult({
    required this.isValid,
    this.payload,
    this.errors = const [],
    this.taskCount = 0,
    this.owner = '',
    this.planName = '',
    this.weeks = const [],
  });

  final bool isValid;
  final ImportTasksPayload? payload;
  final List<String> errors;
  final int taskCount;
  final String owner;
  final String planName;
  final List<int> weeks;
}

class JsonImportValidator {
  const JsonImportValidator._();

  static final RegExp _isoDateRegex = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  static bool isValidIsoDate(String value) {
    if (!_isoDateRegex.hasMatch(value)) {
      return false;
    }
    final parts = value.split('-');
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (year == null || month == null || day == null) {
      return false;
    }
    if (month < 1 || month > 12 || day < 1 || day > 31) {
      return false;
    }
    final parsed = DateTime.utc(year, month, day);
    return parsed.year == year && parsed.month == month && parsed.day == day;
  }

  static JsonImportValidationResult validate(String rawJson) {
    final trimmed = rawJson.trim();
    if (trimmed.isEmpty) {
      return const JsonImportValidationResult(
        isValid: false,
        errors: ['Cole um bloco JSON para validar antes de importar.'],
      );
    }

    final dynamic decoded;
    try {
      decoded = jsonDecode(trimmed);
    } on FormatException catch (e) {
      return JsonImportValidationResult(
        isValid: false,
        errors: ['JSON inválido: ${e.message}'],
      );
    }

    if (decoded is! Map<String, dynamic>) {
      return const JsonImportValidationResult(
        isValid: false,
        errors: ['O JSON deve ser um objeto contendo owner, plan_name e tasks.'],
      );
    }

    final errors = <String>[];

    final rawOwner = decoded['owner'];
    final owner = rawOwner is String ? rawOwner.trim() : '';
    if (rawOwner is! String || owner.isEmpty) {
      errors.add('owner: campo obrigatório (texto não vazio).');
    }

    final rawPlanName = decoded['plan_name'];
    final planName = rawPlanName is String ? rawPlanName.trim() : '';
    if (rawPlanName is! String || planName.isEmpty) {
      errors.add('plan_name: campo obrigatório (texto não vazio).');
    }

    final rawTasks = decoded['tasks'];
    final validTasks = <ImportTaskInput>[];
    final weeksSet = <int>{};

    if (rawTasks is! List) {
      errors.add('tasks: deve ser uma lista de tarefas.');
    } else if (rawTasks.isEmpty) {
      errors.add('tasks: informe pelo menos 1 tarefa para importar.');
    } else {
      for (var i = 0; i < rawTasks.length; i++) {
        final itemLabel = 'Item #${i + 1}';
        final rawItem = rawTasks[i];
        if (rawItem is! Map<String, dynamic>) {
          errors.add('$itemLabel: deve ser um objeto JSON.');
          continue;
        }

        final rawTitle = rawItem['title'];
        final title = rawTitle is String ? rawTitle.trim() : '';
        if (rawTitle is! String || title.isEmpty) {
          errors.add('$itemLabel • title: obrigatório (texto não vazio).');
        }

        final rawDescription = rawItem['description'];
        var description = '';
        if (rawDescription != null && rawDescription is! String) {
          errors.add('$itemLabel • description: deve ser texto.');
        } else if (rawDescription is String) {
          description = rawDescription.trim();
        }

        final rawWeek = rawItem['week'];
        int? week;
        if (rawWeek is! int || rawWeek < 1) {
          errors.add('$itemLabel • week: deve ser um número inteiro >= 1.');
        } else {
          week = rawWeek;
        }

        final rawCategory = rawItem['category'];
        final category = rawCategory is String ? rawCategory.trim() : '';
        if (rawCategory is! String || category.isEmpty) {
          errors.add('$itemLabel • category: obrigatório (texto não vazio).');
        }

        final rawStatus = rawItem['status'];
        TaskStatus? status = TaskStatus.pending;
        if (rawStatus != null) {
          if (rawStatus is! String) {
            errors.add(
              '$itemLabel • status: deve ser pending, in_progress ou completed.',
            );
            status = null;
          } else {
            status = TaskStatus.tryFromApi(rawStatus.trim());
            if (status == null) {
              errors.add(
                '$itemLabel • status: inválido ("$rawStatus"). Use pending, in_progress ou completed.',
              );
            }
          }
        }

        final rawDueDate = rawItem['due_date'];
        final dueDate = rawDueDate is String ? rawDueDate.trim() : '';
        if (rawDueDate is! String || !isValidIsoDate(dueDate)) {
          errors.add(
            '$itemLabel • due_date: use uma data válida no formato YYYY-MM-DD.',
          );
        }

        if (title.isNotEmpty &&
            week != null &&
            category.isNotEmpty &&
            status != null &&
            isValidIsoDate(dueDate) &&
            (rawDescription == null || rawDescription is String)) {
          weeksSet.add(week);
          validTasks.add(
            ImportTaskInput(
              title: title,
              description: description,
              week: week,
              category: category,
              status: status,
              dueDate: dueDate,
            ),
          );
        }
      }
    }

    final sortedWeeks = weeksSet.toList()..sort();

    if (errors.isNotEmpty) {
      return JsonImportValidationResult(
        isValid: false,
        errors: errors,
        taskCount: rawTasks is List ? rawTasks.length : 0,
        owner: owner,
        planName: planName,
        weeks: sortedWeeks,
      );
    }

    return JsonImportValidationResult(
      isValid: true,
      payload: ImportTasksPayload(
        owner: owner,
        planName: planName,
        tasks: validTasks,
      ),
      taskCount: validTasks.length,
      owner: owner,
      planName: planName,
      weeks: sortedWeeks,
    );
  }
}
