enum TaskStatus {
  pending('pending', 'Pendente'),
  inProgress('in_progress', 'Em andamento'),
  completed('completed', 'Concluída');

  const TaskStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static TaskStatus fromApi(String value) {
    return switch (value) {
      'pending' => TaskStatus.pending,
      'in_progress' => TaskStatus.inProgress,
      'completed' => TaskStatus.completed,
      _ => throw FormatException('Status inválido: $value'),
    };
  }

  static TaskStatus? tryFromApi(String value) {
    return switch (value) {
      'pending' => TaskStatus.pending,
      'in_progress' => TaskStatus.inProgress,
      'completed' => TaskStatus.completed,
      _ => null,
    };
  }

  TaskStatus get nextStatus {
    return switch (this) {
      TaskStatus.pending => TaskStatus.inProgress,
      TaskStatus.inProgress => TaskStatus.completed,
      TaskStatus.completed => TaskStatus.pending,
    };
  }
}

class TaskItem {
  const TaskItem({
    required this.id,
    this.planId,
    required this.owner,
    this.planName,
    required this.title,
    required this.description,
    required this.week,
    required this.category,
    required this.status,
    required this.dueDate,
  });

  final int id;
  final int? planId;
  final String owner;
  final String? planName;
  final String title;
  final String description;
  final int week;
  final String category;
  final TaskStatus status;
  final String dueDate;

  factory TaskItem.fromJson(Map<String, dynamic> json) {
    return TaskItem(
      id: (json['id'] as num).toInt(),
      planId: (json['plan_id'] as num?)?.toInt(),
      owner: json['owner'] as String,
      planName: json['plan_name'] as String?,
      title: json['title'] as String,
      description: (json['description'] as String?) ?? '',
      week: (json['week'] as num).toInt(),
      category: json['category'] as String,
      status: TaskStatus.fromApi(json['status'] as String),
      dueDate: json['due_date'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'plan_id': planId,
      'owner': owner,
      'plan_name': planName,
      'title': title,
      'description': description,
      'week': week,
      'category': category,
      'status': status.apiValue,
      'due_date': dueDate,
    };
  }

  TaskItem copyWith({
    TaskStatus? status,
  }) {
    return TaskItem(
      id: id,
      planId: planId,
      owner: owner,
      planName: planName,
      title: title,
      description: description,
      week: week,
      category: category,
      status: status ?? this.status,
      dueDate: dueDate,
    );
  }
}

class ImportTaskInput {
  const ImportTaskInput({
    required this.title,
    required this.description,
    required this.week,
    required this.category,
    required this.status,
    required this.dueDate,
  });

  final String title;
  final String description;
  final int week;
  final String category;
  final TaskStatus status;
  final String dueDate;

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'description': description,
      'week': week,
      'category': category,
      'status': status.apiValue,
      'due_date': dueDate,
    };
  }
}

class ImportTasksPayload {
  const ImportTasksPayload({
    required this.owner,
    required this.planName,
    required this.tasks,
  });

  final String owner;
  final String planName;
  final List<ImportTaskInput> tasks;

  Map<String, dynamic> toJson() {
    return {
      'owner': owner,
      'plan_name': planName,
      'tasks': tasks.map((task) => task.toJson()).toList(),
    };
  }
}

class ImportTasksResult {
  const ImportTasksResult({
    required this.planId,
    required this.owner,
    required this.planName,
    required this.importedCount,
    required this.tasks,
  });

  final int planId;
  final String owner;
  final String planName;
  final int importedCount;
  final List<TaskItem> tasks;

  factory ImportTasksResult.fromJson(Map<String, dynamic> json) {
    final rawTasks = (json['tasks'] as List<dynamic>).cast<Map<String, dynamic>>();
    return ImportTasksResult(
      planId: (json['planId'] as num).toInt(),
      owner: json['owner'] as String,
      planName: json['plan_name'] as String,
      importedCount: (json['importedCount'] as num).toInt(),
      tasks: rawTasks.map(TaskItem.fromJson).toList(),
    );
  }
}

class ProgressBucket {
  const ProgressBucket({
    required this.total,
    required this.completed,
    required this.inProgress,
    required this.pending,
    required this.percentage,
  });

  final int total;
  final int completed;
  final int inProgress;
  final int pending;
  final int percentage;

  static const ProgressBucket empty = ProgressBucket(
    total: 0,
    completed: 0,
    inProgress: 0,
    pending: 0,
    percentage: 0,
  );

  factory ProgressBucket.fromJson(Map<String, dynamic> json) {
    return ProgressBucket(
      total: (json['total'] as num).toInt(),
      completed: (json['completed'] as num).toInt(),
      inProgress: (json['inProgress'] as num).toInt(),
      pending: (json['pending'] as num).toInt(),
      percentage: (json['percentage'] as num).toInt(),
    );
  }
}

class WeekProgress {
  const WeekProgress({
    required this.week,
    required this.progress,
  });

  final int week;
  final ProgressBucket progress;

  factory WeekProgress.fromJson(Map<String, dynamic> json) {
    return WeekProgress(
      week: (json['week'] as num).toInt(),
      progress: ProgressBucket.fromJson(json),
    );
  }
}

class OwnerProgress {
  const OwnerProgress({
    required this.owner,
    required this.progress,
    required this.byWeek,
  });

  final String owner;
  final ProgressBucket progress;
  final List<WeekProgress> byWeek;

  factory OwnerProgress.fromJson(Map<String, dynamic> json) {
    final rawWeeks =
        (json['byWeek'] as List<dynamic>? ?? const []).cast<Map<String, dynamic>>();
    return OwnerProgress(
      owner: json['owner'] as String,
      progress: ProgressBucket.fromJson(json),
      byWeek: rawWeeks.map(WeekProgress.fromJson).toList(),
    );
  }
}

class TasksSummary {
  const TasksSummary({
    required this.overall,
    required this.byWeek,
    required this.byOwner,
  });

  final ProgressBucket overall;
  final List<WeekProgress> byWeek;
  final List<OwnerProgress> byOwner;

  static const TasksSummary empty = TasksSummary(
    overall: ProgressBucket.empty,
    byWeek: [],
    byOwner: [],
  );

  factory TasksSummary.fromJson(Map<String, dynamic> json) {
    final rawWeeks =
        (json['byWeek'] as List<dynamic>? ?? const []).cast<Map<String, dynamic>>();
    final rawOwners =
        (json['byOwner'] as List<dynamic>? ?? const []).cast<Map<String, dynamic>>();
    return TasksSummary(
      overall: ProgressBucket.fromJson(json['overall'] as Map<String, dynamic>),
      byWeek: rawWeeks.map(WeekProgress.fromJson).toList(),
      byOwner: rawOwners.map(OwnerProgress.fromJson).toList(),
    );
  }
}
