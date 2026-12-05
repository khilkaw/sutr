import { Controller, Get, type INestApplication } from '@nestjs/common';
import { APP_FILTER, APP_GUARD } from '@nestjs/core';
import { Test } from '@nestjs/testing';
import request from 'supertest';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { AccessGuard } from '../src/common/access.guard';
import { Public, RequirePermission, SignedIn } from '../src/common/decorators';
import { HttpExceptionFilter } from '../src/common/http-exception.filter';
import { JwtVerifier } from '../src/common/jwt-verifier';
import { MembershipService } from '../src/common/membership.service';

const ORG = '0193e5b0-0000-7000-8000-000000000001';

@Controller()
class ProbeController {
  @Get('open') @Public() open() {
    return { ok: true };
  }
  @Get('me') @SignedIn() me() {
    return { ok: true };
  }
  @Get('award') @RequirePermission('rfq:award') award() {
    return { ok: true };
  }
  @Get('admin') @RequirePermission('admin:orgs:read') admin() {
    return { ok: true };
  }
  @Get('forgotten') forgotten() {
    return { ok: true };
  }
}

const tokens: Record<string, Record<string, unknown>> = {
  buyer: { sub: 'u-buyer', role: 'authenticated', active_org_id: ORG, aal: 'aal1' },
  supplier: { sub: 'u-supplier', role: 'authenticated', active_org_id: ORG, aal: 'aal1' },
  noorg: { sub: 'u-noorg', role: 'authenticated', aal: 'aal1' },
  ops1: { sub: 'u-ops', role: 'authenticated', platform_role: 'ops_admin', aal: 'aal1' },
  ops2: { sub: 'u-ops', role: 'authenticated', platform_role: 'ops_admin', aal: 'aal2' },
  anon: { sub: 'u-anon', role: 'anon' },
};

describe('AccessGuard', () => {
  let app: INestApplication;

  beforeAll(async () => {
    const moduleRef = await Test.createTestingModule({
      controllers: [ProbeController],
      providers: [
        {
          provide: JwtVerifier,
          useValue: {
            verify: (t: string) =>
              tokens[t] ? Promise.resolve(tokens[t]) : Promise.reject(new Error('bad')),
          },
        },
        {
          provide: MembershipService,
          useValue: {
            find: (userId: string) =>
              Promise.resolve(
                userId === 'u-buyer'
                  ? { roles: ['buyer_member'], isBuyer: true, isSupplier: false }
                  : userId === 'u-supplier'
                    ? { roles: ['supplier_member'], isBuyer: false, isSupplier: true }
                    : null,
              ),
          },
        },
        { provide: APP_GUARD, useClass: AccessGuard },
        { provide: APP_FILTER, useClass: HttpExceptionFilter },
      ],
    }).compile();
    app = moduleRef.createNestApplication();
    await app.init();
  });

  afterAll(async () => {
    await app.close();
  });

  const get = (path: string, token?: string) => {
    const r = request(app.getHttpServer()).get(path);
    return token ? r.set('authorization', `Bearer ${token}`) : r;
  };

  it('allows public routes without a token', async () => {
    await get('/open').expect(200);
  });

  it('rejects missing, invalid and non-authenticated tokens with the error envelope', async () => {
    const res = await get('/me').expect(401);
    expect(res.body.error.code).toBe('UNAUTHENTICATED');
    await get('/me', 'garbage').expect(401);
    await get('/me', 'anon').expect(401);
  });

  it('allows signed-in routes for any authenticated user', async () => {
    await get('/me', 'noorg').expect(200);
  });

  it('checks the active org membership for permissions', async () => {
    await get('/award', 'buyer').expect(200);
    const res = await get('/award', 'supplier').expect(403);
    expect(res.body.error.code).toBe('FORBIDDEN');
    await get('/award', 'noorg').expect(403);
  });

  it('requires aal2 for platform permissions', async () => {
    await get('/admin', 'ops1').expect(403);
    await get('/admin', 'ops2').expect(200);
  });

  it('denies routes with no access declaration', async () => {
    await get('/forgotten', 'buyer').expect(500);
  });
});
