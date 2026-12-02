import {
  BadRequestException,
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  ParseIntPipe,
  Patch,
  Post,
  Query,
} from '@nestjs/common';
import { TasksService, type TaskFilters } from './tasks.service.js';
import { TaskStatusSchema } from './schemas/task.schemas.js';

@Controller('api/tasks')
export class TasksController {
  constructor(private readonly tasksService: TasksService) {}

  @Post('import')
  @HttpCode(HttpStatus.CREATED)
  importTasks(@Body() body: unknown) {
    return this.tasksService.importTasks(body);
  }

  @Get('summary')
  getSummary() {
    return this.tasksService.getSummary();
  }

  @Get()
  async findAll(
    @Query('owner') owner?: string,
    @Query('week') week?: string,
    @Query('status') status?: string,
    @Query('category') category?: string,
  ) {
    const filters: TaskFilters = {};

    if (owner && owner.trim().length > 0) {
      filters.owner = owner.trim();
    }

    if (week !== undefined && week !== '') {
      const parsedWeek = Number(week);
      if (!Number.isInteger(parsedWeek) || parsedWeek < 1) {
        throw new BadRequestException({
          message: 'Parâmetro week deve ser um inteiro >= 1',
        });
      }
      filters.week = parsedWeek;
    }

    if (status && status.trim().length > 0) {
      const parsedStatus = TaskStatusSchema.safeParse(status.trim());
      if (!parsedStatus.success) {
        throw new BadRequestException({
          message: 'Parâmetro status inválido (use pending, in_progress ou completed)',
        });
      }
      filters.status = parsedStatus.data;
    }

    if (category && category.trim().length > 0) {
      filters.category = category.trim();
    }

    const tasks = await this.tasksService.findAll(filters);
    return { tasks };
  }

  @Post()
  @HttpCode(HttpStatus.CREATED)
  create(@Body() body: unknown) {
    return this.tasksService.create(body);
  }

  @Patch(':id')
  update(@Param('id', ParseIntPipe) id: number, @Body() body: unknown) {
    return this.tasksService.update(id, body);
  }

  @Delete(':id')
  remove(@Param('id', ParseIntPipe) id: number) {
    return this.tasksService.remove(id);
  }
}
