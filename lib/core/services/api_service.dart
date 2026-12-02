import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:organize_se/core/constants/api_constants.dart';
import 'package:organize_se/features/tasks/models/task_model.dart';

class ApiException implements Exception {
  const ApiException({
    required this.statusCode,
    required this.message,
    this.details = const [],
  });

  final int statusCode;
  final String message;
  final List<String> details;

  @override
  String toString() {
    if (details.isEmpty) {
      return message;
    }
    return '$message\n${details.join('\n')}';
  }
}

class TaskApiService {
  TaskApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const Map<String, String> _jsonHeaders = {
    'Accept': 'application/json',
    'Content-Type': 'application/json; charset=UTF-8',
  };

  Future<List<TaskItem>> fetchTasks({
    String? owner,
    int? week,
    TaskStatus? status,
  }) async {
    final queryParams = <String, String>{};
    if (owner != null && owner.trim().isNotEmpty) {
      queryParams['owner'] = owner.trim();
    }
    if (week != null) {
      queryParams['week'] = week.toString();
    }
    if (status != null) {
      queryParams['status'] = status.apiValue;
    }

    final uri = Uri.parse(ApiConstants.tasksEndpoint).replace(
      queryParameters: queryParams.isEmpty ? null : queryParams,
    );

    final response = await _client.get(uri, headers: _jsonHeaders);
    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final rawTasks =
          (decoded['tasks'] as List<dynamic>).cast<Map<String, dynamic>>();
      return rawTasks.map(TaskItem.fromJson).toList();
    }

    throw _parseError(response, 'Falha ao carregar tarefas.');
  }

  Future<TasksSummary> fetchSummary() async {
    final response = await _client.get(
      Uri.parse(ApiConstants.summaryEndpoint),
      headers: _jsonHeaders,
    );

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      return TasksSummary.fromJson(decoded);
    }

    throw _parseError(response, 'Falha ao carregar resumo de progresso.');
  }

  Future<ImportTasksResult> importTasks(ImportTasksPayload payload) async {
    final response = await _client.post(
      Uri.parse(ApiConstants.importTasksEndpoint),
      headers: _jsonHeaders,
      body: jsonEncode(payload.toJson()),
    );

    if (response.statusCode == 201 || response.statusCode == 200) {
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      return ImportTasksResult.fromJson(decoded);
    }

    throw _parseError(response, 'Falha ao importar tarefas.');
  }

  Future<TaskItem> updateTaskStatus(int id, TaskStatus status) async {
    final response = await _client.patch(
      Uri.parse(ApiConstants.taskByIdEndpoint(id)),
      headers: _jsonHeaders,
      body: jsonEncode({'status': status.apiValue}),
    );

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      return TaskItem.fromJson(decoded);
    }

    throw _parseError(response, 'Falha ao atualizar status da tarefa.');
  }

  Future<void> deleteTask(int id) async {
    final response = await _client.delete(
      Uri.parse(ApiConstants.taskByIdEndpoint(id)),
      headers: _jsonHeaders,
    );

    if (response.statusCode == 200) {
      return;
    }

    throw _parseError(response, 'Falha ao excluir tarefa.');
  }

  ApiException _parseError(http.Response response, String fallbackMessage) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        final rawMessage = decoded['message'];
        final message = rawMessage is String && rawMessage.trim().isNotEmpty
            ? rawMessage
            : fallbackMessage;

        final details = <String>[];
        final rawErrors = decoded['errors'];
        if (rawErrors is List) {
          for (final item in rawErrors) {
            if (item is Map<String, dynamic> && item['message'] is String) {
              details.add(item['message'] as String);
            } else if (item is String) {
              details.add(item);
            }
          }
        }

        return ApiException(
          statusCode: response.statusCode,
          message: message,
          details: details,
        );
      }
    } catch (_) {
      // Ignore malformed error JSON and use fallback.
    }

    return ApiException(
      statusCode: response.statusCode,
      message: '$fallbackMessage (HTTP ${response.statusCode})',
    );
  }
}
