import { Global, Inject, Injectable, Module, type OnModuleDestroy } from '@nestjs/common';
import { createPrismaClient, type PrismaClient } from '@sutr/database';
import { ENV, type Env } from '../config/env';

export const PRISMA = Symbol('PRISMA');

/**
 * Root client. It connects as the database owner and therefore bypasses RLS: use it only through
 * AdminDb for jobs and audited admin work. User requests must use runAsUser (ADR 004).
 */
@Injectable()
export class PrismaLifecycle implements OnModuleDestroy {
  constructor(@Inject(PRISMA) private readonly prisma: PrismaClient) {}
  async onModuleDestroy(): Promise<void> {
    await this.prisma.$disconnect();
  }
}

@Global()
@Module({
  providers: [
    {
      provide: PRISMA,
      inject: [ENV],
      useFactory: (env: Env) =>
        createPrismaClient({ connectionString: env.DATABASE_URL, max: env.DATABASE_POOL_MAX }),
    },
    PrismaLifecycle,
  ],
  exports: [PRISMA],
})
export class DatabaseModule {}
