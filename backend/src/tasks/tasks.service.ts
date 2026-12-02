import {
  BadRequestException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { DatabaseService } from '../database/database.service.js';
import {
  CreateTaskSchema,
  ImportTasksSchema,
  UpdateTaskSchema,
  formatZodErrors,
  type ImportTasksResponse,
  type OwnerProgress,
  type ProgressBucket,
  type TaskRecord,
  type TaskStatus,
  type TasksSummaryResponse,
  type WeekProgress,
} from './schemas/task.schemas.js';

const TASK_SELECT_COLUMNS = `
  id,
  plan_id,
  owner,
  plan_name,
  title,
  description,
  week,
  category,
  status,
  TO_CHAR(due_date, 'YYYY-MM-DD') AS due_date,
  created_at,
  updated_at
`;

export interface TaskFilters {
  owner?: string;
  week?: number;
  status?: TaskStatus;
  category?: string;
}

@Injectable()
export class TasksService {
  constructor(private readonly database: DatabaseService) {}

  async importTasks(rawBody: unknown): Promise<ImportTasksResponse> {
    const parsed = ImportTasksSchema.safeParse(rawBody);
    if (!parsed.success) {
      throw new BadRequestException(formatZodErrors(parsed.error));
    }

    const { owner, plan_name, tasks } = parsed.data;

    return this.database.withTransaction(async (client) => {
      const planResult = await client.query<{ id: number }>(
        `INSERT INTO study_plans (owner, plan_name)
         VALUES ($1, $2)
         RETURNING id`,
        [owner, plan_name],
      );
      const planId = planResult.rows[0].id;

      const inserted: TaskRecord[] = [];
      for (const item of tasks) {
        const taskResult = await client.query<TaskRecord>(
          `INSERT INTO tasks (
             plan_id,
             owner,
             plan_name,
             title,
             description,
             week,
             category,
             status,
             due_date
           )
           VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9::date)
           RETURNING ${TASK_SELECT_COLUMNS}`,
          [
            planId,
            owner,
            plan_name,
            item.title,
            item.description,
            item.week,
            item.category,
            item.status,
            item.due_date,
          ],
        );
        inserted.push(taskResult.rows[0]);
      }

      return {
        planId,
        owner,
        plan_name,
        importedCount: inserted.length,
        tasks: inserted,
      };
    });
  }

  async findAll(filters: TaskFilters = {}): Promise<TaskRecord[]> {
    const conditions: string[] = [];
    const params: unknown[] = [];

    if (filters.owner) {
      params.push(filters.owner.trim());
      conditions.push(`LOWER(owner) = LOWER($${params.length})`);
    }
    if (filters.week !== undefined) {
      params.push(filters.week);
      conditions.push(`week = $${params.length}`);
    }
    if (filters.status) {
      params.push(filters.status);
      conditions.push(`status = $${params.length}`);
    }
    if (filters.category) {
      params.push(filters.category.trim());
      conditions.push(`LOWER(category) = LOWER($${params.length})`);
    }

    const whereClause =
      conditions.length > 0 ? `WHERE ${conditions.join(' AND ')}` : '';

    const result = await this.database.query<TaskRecord>(
      `SELECT ${TASK_SELECT_COLUMNS}
       FROM tasks
       ${whereClause}
       ORDER BY week ASC, due_date ASC, id ASC`,
      params,
    );

    return result.rows;
  }

  async getSummary(): Promise<TasksSummaryResponse> {
    const tasks = await this.findAll();

    const overall = computeProgressBucket(tasks);
    const byWeek = groupByWeek(tasks);

    const ownerBuckets = new Map<string, TaskRecord[]>();
    for (const task of tasks) {
      const key = task.owner.trim().toLowerCase();
      const existing = ownerBuckets.get(key);
      if (existing) {
        existing.push(task);
      } else {
        ownerBuckets.set(key, [task]);
      }
    }

    const byOwner: OwnerProgress[] = Array.from(ownerBuckets.values())
      .map((ownerTasks) => ({
        owner: ownerTasks[0].owner,
        ...computeProgressBucket(ownerTasks),
        byWeek: groupByWeek(ownerTasks),
      }))
      .sort((a, b) => a.owner.localeCompare(b.owner));

    return {
      overall,
      byWeek,
      byOwner,
    };
  }

  async create(rawBody: unknown): Promise<TaskRecord> {
    const parsed = CreateTaskSchema.safeParse(rawBody);
    if (!parsed.success) {
      throw new BadRequestException(formatZodErrors(parsed.error));
    }

    const data = parsed.data;
    const result = await this.database.query<TaskRecord>(
      `INSERT INTO tasks (
         owner,
         plan_name,
         title,
         description,
         week,
         category,
         status,
         due_date
       )
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8::date)
       RETURNING ${TASK_SELECT_COLUMNS}`,
      [
        data.owner,
        data.plan_name ?? null,
        data.title,
        data.description,
        data.week,
        data.category,
        data.status,
        data.due_date,
      ],
    );

    return result.rows[0];
  }

  async update(id: number, rawBody: unknown): Promise<TaskRecord> {
    const parsed = UpdateTaskSchema.safeParse(rawBody);
    if (!parsed.success) {
      throw new BadRequestException(formatZodErrors(parsed.error));
    }

    const data = parsed.data;
    const updates: string[] = [];
    const params: unknown[] = [];

    if (data.title !== undefined) {
      params.push(data.title);
      updates.push(`title = $${params.length}`);
    }
    if (data.description !== undefined) {
      params.push(data.description);
      updates.push(`description = $${params.length}`);
    }
    if (data.week !== undefined) {
      params.push(data.week);
      updates.push(`week = $${params.length}`);
    }
    if (data.category !== undefined) {
      params.push(data.category);
      updates.push(`category = $${params.length}`);
    }
    if (data.status !== undefined) {
      params.push(data.status);
      updates.push(`status = $${params.length}`);
    }
    if (data.due_date !== undefined) {
      params.push(data.due_date);
      updates.push(`due_date = $${params.length}::date`);
    }

    updates.push('updated_at = NOW()');
    params.push(id);

    const result = await this.database.query<TaskRecord>(
      `UPDATE tasks
       SET ${updates.join(', ')}
       WHERE id = $${params.length}
       RETURNING ${TASK_SELECT_COLUMNS}`,
      params,
    );

    if (result.rowCount === 0 || result.rows.length === 0) {
      throw new NotFoundException(`Tarefa #${id} não encontrada`);
    }

    return result.rows[0];
  }

  async remove(id: number): Promise<{ deleted: true; id: number }> {
    const result = await this.database.query<{ id: number }>(
      'DELETE FROM tasks WHERE id = $1 RETURNING id',
      [id],
    );

    if (result.rowCount === 0) {
      throw new NotFoundException(`Tarefa #${id} não encontrada`);
    }

    return { deleted: true, id };
  }
}

function computeProgressBucket(tasks: TaskRecord[]): ProgressBucket {
  const total = tasks.length;
  let completed = 0;
  let inProgress = 0;
  let pending = 0;

  for (const task of tasks) {
    if (task.status === 'completed') {
      completed += 1;
    } else if (task.status === 'in_progress') {
      inProgress += 1;
    } else {
      pending += 1;
    }
  }

  const percentage = total === 0 ? 0 : Math.round((completed / total) * 100);
  return { total, completed, inProgress, pending, percentage };
}

function groupByWeek(tasks: TaskRecord[]): WeekProgress[] {
  const byWeekMap = new Map<number, TaskRecord[]>();
  for (const task of tasks) {
    const bucket = byWeekMap.get(task.week);
    if (bucket) {
      bucket.push(task);
    } else {
      byWeekMap.set(task.week, [task]);
    }
  }

  return Array.from(byWeekMap.entries())
    .sort((a, b) => a[0] - b[0])
    .map(([week, weekTasks]) => ({
      week,
      ...computeProgressBucket(weekTasks),
    }));
}
