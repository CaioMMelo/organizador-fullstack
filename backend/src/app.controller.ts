import { Controller, Get, Optional } from '@nestjs/common';
import { AppService } from './app.service.js';
import { DatabaseService } from './database/database.service.js';

@Controller()
export class AppController {
  constructor(
    private readonly appService: AppService,
    @Optional() private readonly databaseService?: DatabaseService,
  ) {}

  @Get()
  getHello(): string {
    return this.appService.getHello();
  }

  @Get('api/health')
  async getHealth(): Promise<{ status: string; database: 'connected' | 'disconnected' }> {
    const connected = this.databaseService
      ? await this.databaseService.checkConnection()
      : false;
    return {
      status: 'ok',
      database: connected ? 'connected' : 'disconnected',
    };
  }
}
