import './instrument';
import 'reflect-metadata';
import { NestFactory } from '@nestjs/core';
import type { NestExpressApplication } from '@nestjs/platform-express';
import { Logger } from 'nestjs-pino';
import { AppModule } from './app.module';

async function bootstrap(): Promise<void> {
  const app = await NestFactory.create<NestExpressApplication>(AppModule, { bufferLogs: true });
  app.useLogger(app.get(Logger));
  app.setGlobalPrefix('api/v1');
  app.enableShutdownHooks();
  app.disable('x-powered-by');
  // Same-origin only: the web app reaches the API through its /api/v1 rewrite (ADR 007).
  app.enableCors({ origin: false });
  await app.listen(Number(process.env.PORT ?? 4000));
}

void bootstrap();
