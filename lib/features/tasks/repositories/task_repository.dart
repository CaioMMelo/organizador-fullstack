import 'package:organize_se/core/services/api_service.dart';
import 'package:organize_se/features/tasks/models/task_model.dart';

abstract class TaskRepository {
  Future<List<TaskItem>> fetchTasks();
  Future<TasksSummary> fetchSummary();
  Future<ImportTasksResult> importTasks(ImportTasksPayload payload);
  Future<TaskItem> updateTaskStatus(int id, TaskStatus status);
  Future<void> deleteTask(int id);
}

class HttpTaskRepository implements TaskRepository {
  HttpTaskRepository({TaskApiService? apiService})
      : _apiService = apiService ?? TaskApiService();

  final TaskApiService _apiService;

  @override
  Future<List<TaskItem>> fetchTasks() => _apiService.fetchTasks();

  @override
  Future<TasksSummary> fetchSummary() => _apiService.fetchSummary();

  @override
  Future<ImportTasksResult> importTasks(ImportTasksPayload payload) =>
      _apiService.importTasks(payload);

  @override
  Future<TaskItem> updateTaskStatus(int id, TaskStatus status) =>
      _apiService.updateTaskStatus(id, status);

  @override
  Future<void> deleteTask(int id) => _apiService.deleteTask(id);
}
