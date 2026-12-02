import 'package:flutter/foundation.dart';
import 'package:organize_se/core/services/api_service.dart';
import 'package:organize_se/features/tasks/models/task_model.dart';
import 'package:organize_se/features/tasks/repositories/task_repository.dart';

class TasksViewModel extends ChangeNotifier {
  TasksViewModel({required this._repository});

  final TaskRepository _repository;

  List<TaskItem> _tasks = const [];
  TasksSummary _summary = TasksSummary.empty;
  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  String? _selectedOwner;
  int? _selectedWeek;
  TaskStatus? _selectedStatus;

  List<TaskItem> get tasks => _tasks;
  TasksSummary get summary => _summary;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;

  String? get selectedOwner => _selectedOwner;
  int? get selectedWeek => _selectedWeek;
  TaskStatus? get selectedStatus => _selectedStatus;

  List<TaskItem> get filteredTasks {
    return _tasks.where((task) {
      if (_selectedOwner != null &&
          task.owner.toLowerCase() != _selectedOwner!.toLowerCase()) {
        return false;
      }
      if (_selectedWeek != null && task.week != _selectedWeek) {
        return false;
      }
      if (_selectedStatus != null && task.status != _selectedStatus) {
        return false;
      }
      return true;
    }).toList();
  }

  List<int> get availableWeeks {
    final weeks = _tasks.map((t) => t.week).toSet().toList()..sort();
    return weeks;
  }

  Future<void> loadDashboard() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait<Object>([
        _repository.fetchTasks(),
        _repository.fetchSummary(),
      ]);
      _tasks = results[0] as List<TaskItem>;
      _summary = results[1] as TasksSummary;
    } catch (e) {
      _errorMessage = _formatError(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<ImportTasksResult> importTasks(ImportTasksPayload payload) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _repository.importTasks(payload);
      await _refreshSilent();
      return result;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> cycleTaskStatus(TaskItem task) async {
    _errorMessage = null;
    try {
      await _repository.updateTaskStatus(task.id, task.status.nextStatus);
      await _refreshSilent();
    } catch (e) {
      _errorMessage = _formatError(e);
    }
    notifyListeners();
  }

  Future<void> deleteTask(int id) async {
    _errorMessage = null;
    try {
      await _repository.deleteTask(id);
      await _refreshSilent();
    } catch (e) {
      _errorMessage = _formatError(e);
    }
    notifyListeners();
  }

  void selectOwner(String? owner) {
    if (_selectedOwner == owner) {
      _selectedOwner = null;
    } else {
      _selectedOwner = owner;
    }
    notifyListeners();
  }

  void selectWeek(int? week) {
    if (_selectedWeek == week) {
      _selectedWeek = null;
    } else {
      _selectedWeek = week;
    }
    notifyListeners();
  }

  void selectStatus(TaskStatus? status) {
    if (_selectedStatus == status) {
      _selectedStatus = null;
    } else {
      _selectedStatus = status;
    }
    notifyListeners();
  }

  void clearFilters() {
    _selectedOwner = null;
    _selectedWeek = null;
    _selectedStatus = null;
    notifyListeners();
  }

  Future<void> _refreshSilent() async {
    final results = await Future.wait<Object>([
      _repository.fetchTasks(),
      _repository.fetchSummary(),
    ]);
    _tasks = results[0] as List<TaskItem>;
    _summary = results[1] as TasksSummary;
  }

  String _formatError(Object error) {
    if (error is ApiException) {
      return error.toString();
    }
    return 'Não foi possível conectar ao servidor (${error.toString()}).';
  }
}
