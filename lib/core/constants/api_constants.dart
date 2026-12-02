class ApiConstants {
  const ApiConstants._();

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:3000',
  );

  static String get tasksEndpoint => '$baseUrl/api/tasks';
  static String get importTasksEndpoint => '$baseUrl/api/tasks/import';
  static String get summaryEndpoint => '$baseUrl/api/tasks/summary';
  static String taskByIdEndpoint(int id) => '$baseUrl/api/tasks/$id';
}
