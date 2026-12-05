import type { OrgRole, PlatformRole } from '@sutr/permissions';
import type { Request } from 'express';

export interface AuthContext {
  userId: string;
  activeOrgId: string | null;
  platformRole: PlatformRole | undefined;
  aal: 'aal1' | 'aal2';
  /** Verified JWT claims, forwarded to Postgres for RLS. */
  claims: Record<string, unknown> & { sub: string; role: 'authenticated' };
  membership?: { roles: OrgRole[]; isBuyer: boolean; isSupplier: boolean } | null;
}

export interface SutrRequest extends Request {
  id: string;
  auth?: AuthContext;
}
