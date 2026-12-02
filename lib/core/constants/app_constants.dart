class AppConstants {
  const AppConstants._();

  static const String appTitle = 'Organize-se';
  static const String appSubtitle = 'Embaixadores Estudantis Google';

  static const String sampleImportJson = '''{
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
      "title": "Publicar post #1 da série FinFlow",
      "description": "Compartilhar arquitetura inicial no LinkedIn/GitHub",
      "week": 1,
      "category": "portfolio",
      "status": "in_progress",
      "due_date": "2026-12-10"
    }
  ]
}''';
}
