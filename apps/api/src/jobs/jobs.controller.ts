import {
  BadRequestException,
  Controller,
  Get,
  HttpCode,
  Inject,
  Param,
  Post,
  UseGuards,
} from '@nestjs/common';
import { Internal } from '../common/decorators';
import { InternalSecretGuard } from '../common/internal-secret.guard';
import { QUEUES, type QueueName } from './job-registry';
import { JobRunnerService, type RunResult } from './job-runner.service';

/** Triggered every minute by pg_cron (pg_net) and every 5 minutes by Vercel Cron (ADR 005). */
@Controller('internal/jobs')
@Internal()
@UseGuards(InternalSecretGuard)
export class JobsController {
  constructor(@Inject(JobRunnerService) private readonly runner: JobRunnerService) {}

  @Post(':queue/run')
  @HttpCode(200)
  async run(@Param('queue') queue: string): Promise<RunResult> {
    if (!(QUEUES as readonly string[]).includes(queue))
      throw new BadRequestException('Unknown queue');
    return this.runner.runBatch(queue as QueueName);
  }

  /** Vercel Cron backstop (Vercel Cron sends GET): drain every queue once. */
  @Get('run-all')
  @HttpCode(200)
  async runAll(): Promise<RunResult[]> {
    const results: RunResult[] = [];
    for (const queue of QUEUES)
      results.push(await this.runner.runBatch(queue, 20, Date.now() + 8_000));
    return results;
  }
}
