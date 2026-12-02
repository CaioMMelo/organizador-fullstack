import { z } from 'zod';

export const TaskStatusSchema = z.enum(['pending', 'in_progress', 'completed']);
export type TaskStatus = z.infer<typeof TaskStatusSchema>;

const ISO_DATE_REGEX = /^\d{4}-\d{2}-\d{2}$/;

export function isValidIsoDate(value: string): boolean {
  if (!ISO_DATE_REGEX.test(value)) {
    return false;
  }

  const [yearStr, monthStr, dayStr] = value.split('-');
  const year = Number(yearStr);
  const month = Number(monthStr);
  const day = Number(dayStr);

  if (month < 1 || month > 12 || day < 1 || day > 31) {
    return false;
  }

  const parsed = new Date(Date.UTC(year, month - 1, day));
  return (
    parsed.getUTCFullYear() === year &&
    parsed.getUTCMonth() === month - 1 &&
    parsed.getUTCDate() === day
  );
}

const DueDateSchema = z
  .string({ error: 'due_date deve ser uma string no formato YYYY-MM-DD' })
  .trim()
  .refine(isValidIsoDate, {
    message: 'Formato inválido, use YYYY-MM-DD com data válida',
  });

export const ImportTaskItemSchema = z.object({
  title: z
    .string({ error: 'title é obrigatório e deve ser texto' })
    .trim()
    .min(1, 'title não pode ser vazio')
    .max(255, 'title deve ter no máximo 255 caracteres'),
  description: z
    .string({ error: 'description deve ser texto' })
    .trim()
    .optional()
    .default(''),
  week: z
    .number({ error: 'week deve ser um número inteiro >= 1' })
    .int('week deve ser um número inteiro')
    .min(1, 'week deve ser maior ou igual a 1'),
  category: z
    .string({ error: 'category é obrigatório e deve ser texto' })
    .trim()
    .min(1, 'category não pode ser vazio')
    .max(100, 'category deve ter no máximo 100 caracteres'),
  status: TaskStatusSchema.optional().default('pending'),
  due_date: DueDateSchema,
});

export const ImportTasksSchema = z.object({
  owner: z
    .string({ error: 'owner é obrigatório e deve ser texto' })
    .trim()
    .min(1, 'owner não pode ser vazio')
    .max(100, 'owner deve ter no máximo 100 caracteres'),
  plan_name: z
    .string({ error: 'plan_name é obrigatório e deve ser texto' })
    .trim()
    .min(1, 'plan_name não pode ser vazio')
    .max(255, 'plan_name deve ter no máximo 255 caracteres'),
  tasks: z
    .array(ImportTaskItemSchema, {
      error: 'tasks deve ser uma lista de tarefas',
    })
    .min(1, 'Informe pelo menos uma tarefa para importar')
    .max(500, 'Limite máximo de 500 tarefas por importação'),
});

export const CreateTaskSchema = z.object({
  owner: z
    .string({ error: 'owner é obrigatório' })
    .trim()
    .min(1, 'owner não pode ser vazio')
    .max(100, 'owner deve ter no máximo 100 caracteres'),
  plan_name: z
    .string()
    .trim()
    .max(255, 'plan_name deve ter no máximo 255 caracteres')
    .optional(),
  title: z
    .string({ error: 'title é obrigatório' })
    .trim()
    .min(1, 'title não pode ser vazio')
    .max(255, 'title deve ter no máximo 255 caracteres'),
  description: z.string().trim().optional().default(''),
  week: z
    .number({ error: 'week deve ser um número inteiro >= 1' })
    .int('week deve ser um número inteiro')
    .min(1, 'week deve ser maior ou igual a 1'),
  category: z
    .string({ error: 'category é obrigatório' })
    .trim()
    .min(1, 'category não pode ser vazio')
    .max(100, 'category deve ter no máximo 100 caracteres'),
  status: TaskStatusSchema.optional().default('pending'),
  due_date: DueDateSchema,
});

export const UpdateTaskSchema = z
  .object({
    title: z
      .string()
      .trim()
      .min(1, 'title não pode ser vazio')
      .max(255, 'title deve ter no máximo 255 caracteres')
      .optional(),
    description: z.string().trim().optional(),
    week: z
      .number()
      .int('week deve ser um número inteiro')
      .min(1, 'week deve ser maior ou igual a 1')
      .optional(),
    category: z
      .string()
      .trim()
      .min(1, 'category não pode ser vazio')
      .max(100, 'category deve ter no máximo 100 caracteres')
      .optional(),
    status: TaskStatusSchema.optional(),
    due_date: DueDateSchema.optional(),
  })
  .refine((obj) => Object.keys(obj).length > 0, {
    message: 'Informe ao menos um campo para atualizar',
  });

export interface ValidationIssueItem {
  path: string;
  itemIndex: number | null;
  field: string;
  message: string;
}

export interface FormattedValidationError {
  message: string;
  errors: ValidationIssueItem[];
}

export function formatZodErrors(error: z.ZodError): FormattedValidationError {
  const errors: ValidationIssueItem[] = error.issues.map((issue) => {
    const rawPath = issue.path;
    let itemIndex: number | null = null;
    let field = rawPath.map(String).join('.') || 'body';

    if (rawPath[0] === 'tasks' && typeof rawPath[1] === 'number') {
      itemIndex = rawPath[1];
      field = rawPath.slice(2).map(String).join('.') || 'item';
    }

    const path = rawPath
      .map((segment) => (typeof segment === 'number' ? `[${segment}]` : `.${String(segment)}`))
      .join('')
      .replace(/^\./, '')
      .replace(/\.\[/g, '[');

    const prefix =
      itemIndex !== null ? `Item #${itemIndex + 1} (${field})` : field;

    return {
      path: path || 'body',
      itemIndex,
      field,
      message: `${prefix}: ${issue.message}`,
    };
  });

  return {
    message: `Erro de validação: ${errors.map((e) => e.message).join('; ')}`,
    errors,
  };
}

export type ImportTaskItemDto = z.infer<typeof ImportTaskItemSchema>;
export type ImportTasksDto = z.infer<typeof ImportTasksSchema>;
export type CreateTaskDto = z.infer<typeof CreateTaskSchema>;
export type UpdateTaskDto = z.infer<typeof UpdateTaskSchema>;

export interface TaskRecord {
  id: number;
  plan_id: number | null;
  owner: string;
  plan_name: string | null;
  title: string;
  description: string;
  week: number;
  category: string;
  status: TaskStatus;
  due_date: string;
  created_at?: string;
  updated_at?: string;
}

export interface ImportTasksResponse {
  planId: number;
  owner: string;
  plan_name: string;
  importedCount: number;
  tasks: TaskRecord[];
}

export interface ProgressBucket {
  total: number;
  completed: number;
  inProgress: number;
  pending: number;
  percentage: number;
}

export interface WeekProgress extends ProgressBucket {
  week: number;
}

export interface OwnerProgress extends ProgressBucket {
  owner: string;
  byWeek: WeekProgress[];
}

export interface TasksSummaryResponse {
  overall: ProgressBucket;
  byWeek: WeekProgress[];
  byOwner: OwnerProgress[];
}
