import { Global, Module } from '@nestjs/common';
import { APP_FILTER, APP_GUARD } from '@nestjs/core';
import { SentryModule } from '@sentry/nestjs/setup';
import { LoggerModule } from 'nestjs-pino';
import { AccessGuard } from './common/access.guard';
import { HttpExceptionFilter } from './common/http-exception.filter';
import { JwtVerifier } from './common/jwt-verifier';
import { MembershipService } from './common/membership.service';
import { ENV, type Env, loadEnv } from './config/env';
import { loggerParams } from './config/logging';
import { DatabaseModule } from './database/database.module';
import { HealthController } from './health/health.controller';
import { defaultHandlers } from './jobs/job-registry';
import { JOB_HANDLERS, JobRunnerService } from './jobs/job-runner.service';
import { JobsController } from './jobs/jobs.controller';

const env: Env = loadEnv();

@Global()
@Module({
  providers: [{ provide: ENV, useValue: env }],
  exports: [ENV],
})
class EnvModule {}

@Module({
  imports: [
    SentryModule.forRoot(),
    EnvModule,
    LoggerModule.forRoot(loggerParams(env)),
    DatabaseModule,
  ],
  controllers: [HealthController, JobsController],
  providers: [
    JwtVerifier,
    MembershipService,
    JobRunnerService,
    { provide: JOB_HANDLERS, useValue: defaultHandlers },
    { provide: APP_GUARD, useClass: AccessGuard },
    { provide: APP_FILTER, useClass: HttpExceptionFilter },
  ],
})
export class AppModule {}
