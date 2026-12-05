import { Inject, Injectable } from '@nestjs/common';
import type { PrismaClient } from '@sutr/database';
import { ORG_ROLES, type OrgRole } from '@sutr/permissions';
import { PRISMA } from '../database/database.module';

export interface Membership {
  roles: OrgRole[];
  isBuyer: boolean;
  isSupplier: boolean;
}

/** Loads the caller's active membership once per request. Reads the table, not the token (ADR 007). */
@Injectable()
export class MembershipService {
  constructor(@Inject(PRISMA) private readonly prisma: PrismaClient) {}

  async find(userId: string, orgId: string): Promise<Membership | null> {
    const row = await this.prisma.organizationMember.findFirst({
      where: { userId, orgId, status: 'active', org: { status: 'active' } },
      select: { roles: true, org: { select: { isBuyer: true, isSupplier: true } } },
    });
    if (!row) return null;
    return {
      roles: row.roles.filter((r): r is OrgRole => (ORG_ROLES as readonly string[]).includes(r)),
      isBuyer: row.org.isBuyer,
      isSupplier: row.org.isSupplier,
    };
  }
}
