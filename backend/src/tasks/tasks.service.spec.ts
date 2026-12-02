import { BadRequestException, NotFoundException } from '@nestjs/common';
import type { Pool, PoolClient } from 'pg';
import { describe, expect, it, vi } from 'vitest';
import { DatabaseService } from '../database/database.service.js';
import type { TaskRecord } from './schemas/task.schemas.js';
import { TasksService } from './tasks.service.js';

function makeMockDatabase(overrides?: Partial<DatabaseService>): DatabaseService {
  return {
    query: vi.fn(),
    withTransaction: vi.fn(),
    checkConnection: vi.fn(),
    ensureSchema: vi.fn(),
    onModuleInit: vi.fn(),
    onModuleDestroy: vi.fn(),
    ...overrides,
  } as unknown as DatabaseService;
}

describe('DatabaseService.withTransaction', () => {
  it('commits transaction on success and releases client', async () => {
    const query = vi.fn().mockResolvedValue({ rows: [], rowCount: 0 });
    const release = vi.fn();
    const mockClient = { query, release } as unknown as PoolClient;
    const mockPool = {
      connect: vi.fn().mockResolvedValue(mockClient),
      end: vi.fn(),
    } as unknown as Pool;

    const db = new DatabaseService(mockPool);
    const result = await db.withTransaction(async (client) => {
      await client.query('INSERT INTO study_plans VALUES (1)');
      return 'ok';
    });

    expect(result).toBe('ok');
    expect(query).toHaveBeenNthCalledWith(1, 'BEGIN');
    expect(query).toHaveBeenNthCalledWith(2, 'INSERT INTO study_plans VALUES (1)');
    expect(query).toHaveBeenNthCalledWith(3, 'COMMIT');
    expect(release).toHaveBeenCalledTimes(1);
  });

  it('rolls back transaction on mid-batch error and releases client', async () => {
    const query = vi.fn().mockResolvedValue({ rows: [], rowCount: 0 });
    const release = vi.fn();
    const mockClient = { query, release } as unknown as PoolClient;
    const mockPool = {
      connect: vi.fn().mockResolvedValue(mockClient),
      end: vi.fn(),
    } as unknown as Pool;

    const db = new DatabaseService(mockPool);

    await expect(
      db.withTransaction(async () => {
        throw new Error('simulated constraint failure');
      }),
    ).rejects.toThrow('simulated constraint failure');

    expect(query).toHaveBeenNthCalledWith(1, 'BEGIN');
    expect(query).toHaveBeenNthCalledWith(2, 'ROLLBACK');
    expect(release).toHaveBeenCalledTimes(1);
  });
});

describe('TasksService', () => {
  it('imports a valid PRD JSON batch atomically inside a transaction', async () => {
    const clientQuery = vi
      .fn()
      .mockResolvedValueOnce({ rows: [{ id: 10 }], rowCount: 1 })
      .mockResolvedValueOnce({
        rows: [
          {
            id: 101,
            plan_id: 10,
            owner: 'caio',
            plan_name: 'Plano Embaixador Google - Mês 1',
            title: 'Concluir módulo Introduction to Generative AI',
            description: 'Google Cloud Skills Boost - gerar badge oficial',
            week: 1,
            category: 'estudo',
            status: 'pending',
            due_date: '2026-12-08',
          },
        ],
        rowCount: 1,
      })
      .mockResolvedValueOnce({
        rows: [
          {
            id: 102,
            plan_id: 10,
            owner: 'caio',
            plan_name: 'Plano Embaixador Google - Mês 1',
            title: 'Publicar post #1 FinFlow',
            description: '',
            week: 2,
            category: 'portfolio',
            status: 'in_progress',
            due_date: '2026-12-15',
          },
        ],
        rowCount: 1,
      });

    const withTransaction = vi.fn(
      async <T>(fn: (client: PoolClient) => Promise<T>): Promise<T> =>
        fn({ query: clientQuery } as unknown as PoolClient),
    );
    const db = makeMockDatabase({ withTransaction });
    const service = new TasksService(db);

    const response = await service.importTasks({
      owner: 'caio',
      plan_name: 'Plano Embaixador Google - Mês 1',
      tasks: [
        {
          title: 'Concluir módulo Introduction to Generative AI',
          description: 'Google Cloud Skills Boost - gerar badge oficial',
          week: 1,
          category: 'estudo',
          status: 'pending',
          due_date: '2026-12-08',
        },
        {
          title: 'Publicar post #1 FinFlow',
          week: 2,
          category: 'portfolio',
          status: 'in_progress',
          due_date: '2026-12-15',
        },
      ],
    });

    expect(withTransaction).toHaveBeenCalledTimes(1);
    expect(response.planId).toBe(10);
    expect(response.importedCount).toBe(2);
    expect(response.tasks).toHaveLength(2);
    expect(response.tasks[1].description).toBe('');
  });

  it('rejects invalid payload with item-level errors without starting a transaction', async () => {
    const withTransaction = vi.fn();
    const db = makeMockDatabase({ withTransaction });
    const service = new TasksService(db);

    try {
      await service.importTasks({
        owner: '',
        plan_name: 'Plano Mês 1',
        tasks: [
          {
            title: 'Tarefa ok',
            week: 1,
            category: 'estudo',
            status: 'pending',
            due_date: '2026-12-08',
          },
          {
            title: 'Tarefa com data inválida',
            week: 0,
            category: 'estudo',
            status: 'invalid_status',
            due_date: '2026-02-30',
          },
        ],
      });
      expect.unreachable('Should have thrown BadRequestException');
    } catch (error) {
      expect(error).toBeInstanceOf(BadRequestException);
      const body = (error as BadRequestException).getResponse() as {
        message: string;
        errors: Array<{ itemIndex: number | null; field: string; message: string }>;
      };
      expect(body.errors.some((e) => e.field === 'owner')).toBe(true);
      expect(body.errors.some((e) => e.itemIndex === 1 && e.field === 'week')).toBe(true);
      expect(body.errors.some((e) => e.itemIndex === 1 && e.field === 'status')).toBe(true);
      expect(body.errors.some((e) => e.itemIndex === 1 && e.field === 'due_date')).toBe(true);
    }

    expect(withTransaction).not.toHaveBeenCalled();
  });

  it('rejects empty tasks array without touching database', async () => {
    const withTransaction = vi.fn();
    const db = makeMockDatabase({ withTransaction });
    const service = new TasksService(db);

    await expect(
      service.importTasks({
        owner: 'caio',
        plan_name: 'Plano Vazio',
        tasks: [],
      }),
    ).rejects.toBeInstanceOf(BadRequestException);

    expect(withTransaction).not.toHaveBeenCalled();
  });

  it('computes overall, weekly, and per-owner summary for two-student accountability', async () => {
    const rows: TaskRecord[] = [
      {
        id: 1,
        plan_id: 1,
        owner: 'caio',
        plan_name: 'Mês 1',
        title: 'T1',
        description: '',
        week: 1,
        category: 'estudo',
        status: 'completed',
        due_date: '2026-12-08',
      },
      {
        id: 2,
        plan_id: 1,
        owner: 'caio',
        plan_name: 'Mês 1',
        title: 'T2',
        description: '',
        week: 2,
        category: 'portfolio',
        status: 'pending',
        due_date: '2026-12-15',
      },
      {
        id: 3,
        plan_id: 2,
        owner: 'ana',
        plan_name: 'Mês 1',
        title: 'T3',
        description: '',
        week: 1,
        category: 'estudo',
        status: 'completed',
        due_date: '2026-12-08',
      },
      {
        id: 4,
        plan_id: 2,
        owner: 'ana',
        plan_name: 'Mês 1',
        title: 'T4',
        description: '',
        week: 1,
        category: 'entregavel',
        status: 'in_progress',
        due_date: '2026-12-09',
      },
    ];

    const db = makeMockDatabase({
      query: vi.fn().mockResolvedValue({ rows, rowCount: rows.length }),
    });
    const service = new TasksService(db);

    const summary = await service.getSummary();

    expect(summary.overall).toEqual({
      total: 4,
      completed: 2,
      inProgress: 1,
      pending: 1,
      percentage: 50,
    });
    expect(summary.byWeek).toHaveLength(2);
    expect(summary.byWeek[0]).toMatchObject({ week: 1, total: 3, completed: 2, percentage: 67 });
    expect(summary.byWeek[1]).toMatchObject({ week: 2, total: 1, completed: 0, percentage: 0 });
    expect(summary.byOwner).toHaveLength(2);
    expect(summary.byOwner[0]).toMatchObject({ owner: 'ana', total: 2, completed: 1, percentage: 50 });
    expect(summary.byOwner[1]).toMatchObject({ owner: 'caio', total: 2, completed: 1, percentage: 50 });
  });

  it('throws NotFoundException when updating or deleting a non-existent task', async () => {
    const db = makeMockDatabase({
      query: vi.fn().mockResolvedValue({ rows: [], rowCount: 0 }),
    });
    const service = new TasksService(db);

    await expect(service.update(999, { status: 'completed' })).rejects.toBeInstanceOf(
      NotFoundException,
    );
    await expect(service.remove(999)).rejects.toBeInstanceOf(NotFoundException);
  });
});
