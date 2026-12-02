import 'package:material_ui/material_ui.dart';
import 'package:organize_se/app/routes.dart';
import 'package:organize_se/app/theme.dart';
import 'package:organize_se/core/constants/app_constants.dart';
import 'package:organize_se/features/home/home_page.dart';
import 'package:organize_se/features/tasks/repositories/task_repository.dart';

class OrganizeSeApp extends StatelessWidget {
  const OrganizeSeApp({
    super.key,
    this.repository,
  });

  final TaskRepository? repository;

  @override
  Widget build(BuildContext context) {
    final effectiveRepository = repository ?? HttpTaskRepository();

    return MaterialApp(
      title: AppConstants.appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      initialRoute: AppRoutes.home,
      routes: {
        AppRoutes.home: (_) => HomePage(repository: effectiveRepository),
      },
    );
  }
}
