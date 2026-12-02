import 'package:material_ui/material_ui.dart';
import 'package:organize_se/app/theme.dart';
import 'package:organize_se/core/constants/app_constants.dart';
import 'package:organize_se/core/services/api_service.dart';
import 'package:organize_se/core/utils/validators.dart';
import 'package:organize_se/features/tasks/models/task_model.dart';

typedef SubmitImportCallback = Future<ImportTasksResult> Function(
  ImportTasksPayload payload,
);

class ImportJsonModal extends StatefulWidget {
  const ImportJsonModal({
    super.key,
    required this.onSubmit,
  });

  final SubmitImportCallback onSubmit;

  @override
  State<ImportJsonModal> createState() => _ImportJsonModalState();
}

class _ImportJsonModalState extends State<ImportJsonModal> {
  final TextEditingController _controller = TextEditingController();
  JsonImportValidationResult _validation = const JsonImportValidationResult(
    isValid: false,
  );
  bool _isSubmitting = false;
  String? _submitError;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onJsonChanged(String value) {
    setState(() {
      _submitError = null;
      _validation = JsonImportValidator.validate(value);
    });
  }

  void _loadSample() {
    _controller.text = AppConstants.sampleImportJson;
    _onJsonChanged(_controller.text);
  }

  void _clearInput() {
    _controller.clear();
    _onJsonChanged('');
  }

  Future<void> _handleConfirm() async {
    final payload = _validation.payload;
    if (!_validation.isValid || payload == null || _isSubmitting) {
      return;
    }

    setState(() {
      _isSubmitting = true;
      _submitError = null;
    });

    try {
      final result = await widget.onSubmit(payload);
      if (mounted) {
        Navigator.of(context).pop(result);
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _submitError = e.toString();
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _submitError = 'Erro ao enviar importação: $e';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasText = _controller.text.trim().isNotEmpty;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720, maxHeight: 760),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.data_object_rounded, color: AppTheme.googleBlue),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Importar Plano via JSON',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Fechar',
                    onPressed:
                        _isSubmitting ? null : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Cole o JSON padronizado do cronograma para criar todas as tarefas em uma única transação atômica.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _isSubmitting ? null : _loadSample,
                    icon: const Icon(Icons.auto_fix_high, size: 18),
                    label: const Text('Carregar exemplo'),
                  ),
                  TextButton.icon(
                    onPressed: _isSubmitting || !hasText ? null : _clearInput,
                    icon: const Icon(Icons.clear, size: 18),
                    label: const Text('Limpar'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        key: const Key('import_json_textfield'),
                        controller: _controller,
                        enabled: !_isSubmitting,
                        onChanged: _onJsonChanged,
                        minLines: 8,
                        maxLines: 14,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 13,
                        ),
                        decoration: const InputDecoration(
                          hintText:
                              '{\n  "owner": "caio",\n  "plan_name": "Plano Embaixador Google - Mês 1",\n  "tasks": [...]\n}',
                          alignLabelWithHint: true,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _ValidationPreviewBox(
                        hasText: hasText,
                        validation: _validation,
                      ),
                      if (_submitError != null) ...[
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.errorContainer,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _submitError!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onErrorContainer,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed:
                        _isSubmitting ? null : () => Navigator.of(context).pop(),
                    child: const Text('Cancelar'),
                  ),
                  const SizedBox(width: 10),
                  FilledButton.icon(
                    key: const Key('confirm_import_button'),
                    onPressed: (_validation.isValid && !_isSubmitting)
                        ? _handleConfirm
                        : null,
                    icon: _isSubmitting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.cloud_upload_outlined),
                    label: Text(
                      _validation.isValid
                          ? 'Importar ${_validation.taskCount} tarefa(s)'
                          : 'Importar tarefas',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ValidationPreviewBox extends StatelessWidget {
  const _ValidationPreviewBox({
    required this.hasText,
    required this.validation,
  });

  final bool hasText;
  final JsonImportValidationResult validation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (!hasText) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Text(
          'Campos obrigatórios: owner, plan_name e tasks[] (title, week >= 1, category, due_date YYYY-MM-DD, status opcional).',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }

    if (!validation.isValid) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.colorScheme.errorContainer.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.colorScheme.error.withValues(alpha: 0.5)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.error_outline,
                  size: 18,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(width: 8),
                Text(
                  'Corrija os erros antes de importar (${validation.errors.length})',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.error,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...validation.errors.take(6).map(
                  (err) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      '• $err',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                ),
            if (validation.errors.length > 6)
              Text(
                '... e mais ${validation.errors.length - 6} erro(s).',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onErrorContainer,
                  fontStyle: FontStyle.italic,
                ),
              ),
          ],
        ),
      );
    }

    final payload = validation.payload!;
    final weeksText = validation.weeks.map((w) => 'S$w').join(', ');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.googleGreen.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.googleGreen.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.check_circle_outline,
                size: 18,
                color: AppTheme.googleGreen,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${validation.taskCount} tarefa(s) pronta(s) para importar',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: AppTheme.googleGreen,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Responsável: ${validation.owner} • Plano: ${validation.planName} • Semanas: $weeksText',
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          ...payload.tasks.take(3).map(
                (t) => Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text(
                    '• [S${t.week} | ${t.category}] ${t.title}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ),
          if (payload.tasks.length > 3)
            Text(
              '... +${payload.tasks.length - 3} tarefa(s) no lote',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }
}
