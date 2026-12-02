import 'package:material_ui/material_ui.dart';
import 'package:organize_se/app/theme.dart';
import 'package:organize_se/features/tasks/models/task_model.dart';

class QuickAccessCard extends StatelessWidget {
  const QuickAccessCard({
    super.key,
    required this.ownerProgress,
    required this.isSelected,
    required this.onTap,
  });

  final OwnerProgress ownerProgress;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = ownerProgress.progress;
    final ratio = p.total == 0 ? 0.0 : p.completed / p.total;
    final initial = ownerProgress.owner.isNotEmpty
        ? ownerProgress.owner[0].toUpperCase()
        : '?';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 240,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.googleBlue.withValues(alpha: 0.07)
              : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? AppTheme.googleBlue
                : theme.colorScheme.outlineVariant.withValues(alpha: 0.7),
            width: isSelected ? 1.8 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: isSelected
                      ? AppTheme.googleBlue
                      : theme.colorScheme.primaryContainer,
                  foregroundColor: isSelected
                      ? Colors.white
                      : theme.colorScheme.onPrimaryContainer,
                  child: Text(
                    initial,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ownerProgress.owner,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${p.completed}/${p.total} concluídas',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${p.percentage}%',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppTheme.googleBlue,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 7,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
                color: isSelected ? AppTheme.googleBlue : AppTheme.googleGreen,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
