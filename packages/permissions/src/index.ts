/**
 * Permission strings and role map (ADR 008). Source of truth for the API guard and for hiding
 * actions in the web UI. The table in docs/api/endpoint-inventory.md mirrors this file.
 */

export const ORG_ROLES = [
  'owner',
  'admin',
  'buyer_member',
  'supplier_member',
  'finance_approver',
] as const;
export type OrgRole = (typeof ORG_ROLES)[number];

export const PLATFORM_ROLES = ['super_admin', 'ops_admin'] as const;
export type PlatformRole = (typeof PLATFORM_ROLES)[number];

export const ORG_PERMISSIONS = [
  'org:read',
  'org:update',
  'org:members:read',
  'org:members:manage',
  'org:ownership:transfer',
  'org:audit:read',
  'supplier:profile:write',
  'verification:submit',
  'catalogue:write',
  'files:upload',
  'saved:write',
  'rfq:create',
  'rfq:update',
  'rfq:submit',
  'rfq:read',
  'rfq:evaluate',
  'rfq:award',
  'rfq:cancel',
  'rfq:close',
  'rfq:inbox:read',
  'rfq:respond',
  'quotation:write',
  'quotation:submit',
  'quotation:withdraw',
  'order:record',
  'order:read',
  'conversation:read',
  'conversation:write',
  'conversation:block',
  'crm:read',
  'crm:write',
  'dashboard:buyer',
  'dashboard:supplier',
] as const;
export type OrgPermission = (typeof ORG_PERMISSIONS)[number];

export const PLATFORM_PERMISSIONS = [
  'admin:orgs:read',
  'admin:users:read',
  'admin:orgs:suspend',
  'admin:users:suspend',
  'admin:verification:decide',
  'admin:products:moderate',
  'admin:rfqs:review',
  'admin:reports:handle',
  'admin:taxonomy:write',
  'admin:flags:write',
  'admin:platform-admins:manage',
  'admin:jobs:read',
  'admin:jobs:requeue',
  'admin:audit:read',
] as const;
export type PlatformPermission = (typeof PLATFORM_PERMISSIONS)[number];

export type Permission = OrgPermission | PlatformPermission;

/** Permissions that need the active org to have the buyer or supplier capability. */
export const BUYER_PERMISSIONS: ReadonlySet<OrgPermission> = new Set<OrgPermission>([
  'rfq:create',
  'rfq:update',
  'rfq:submit',
  'rfq:read',
  'rfq:evaluate',
  'rfq:award',
  'rfq:cancel',
  'rfq:close',
  'order:record',
  'dashboard:buyer',
]);

export const SUPPLIER_PERMISSIONS: ReadonlySet<OrgPermission> = new Set<OrgPermission>([
  'supplier:profile:write',
  'verification:submit',
  'catalogue:write',
  'rfq:inbox:read',
  'rfq:respond',
  'quotation:write',
  'quotation:submit',
  'quotation:withdraw',
  'crm:read',
  'crm:write',
  'dashboard:supplier',
]);

const ALL_MEMBERS: OrgPermission[] = ['org:read', 'org:members:read', 'saved:write', 'order:read'];

const BUYER_WORK: OrgPermission[] = [
  'files:upload',
  'rfq:create',
  'rfq:update',
  'rfq:submit',
  'rfq:read',
  'rfq:evaluate',
  'rfq:award',
  'rfq:cancel',
  'rfq:close',
  'order:record',
  'conversation:read',
  'conversation:write',
  'dashboard:buyer',
];

const SUPPLIER_WORK: OrgPermission[] = [
  'files:upload',
  'supplier:profile:write',
  'catalogue:write',
  'rfq:inbox:read',
  'rfq:respond',
  'quotation:write',
  'quotation:submit',
  'conversation:read',
  'conversation:write',
  'crm:read',
  'crm:write',
  'dashboard:supplier',
];

const ADMIN_EXTRA: OrgPermission[] = [
  'org:update',
  'org:members:manage',
  'org:audit:read',
  'verification:submit',
  'quotation:withdraw',
  'conversation:block',
];

export const ORG_ROLE_PERMISSIONS: Record<OrgRole, ReadonlySet<OrgPermission>> = {
  owner: new Set([
    ...ALL_MEMBERS,
    ...BUYER_WORK,
    ...SUPPLIER_WORK,
    ...ADMIN_EXTRA,
    'org:ownership:transfer',
  ]),
  admin: new Set([...ALL_MEMBERS, ...BUYER_WORK, ...SUPPLIER_WORK, ...ADMIN_EXTRA]),
  buyer_member: new Set([...ALL_MEMBERS, ...BUYER_WORK]),
  supplier_member: new Set([...ALL_MEMBERS, ...SUPPLIER_WORK]),
  finance_approver: new Set<OrgPermission>([
    ...ALL_MEMBERS,
    'rfq:read',
    'rfq:evaluate',
    'rfq:award',
    'rfq:cancel',
    'rfq:close',
    'order:record',
    'dashboard:buyer',
  ]),
};

const OPS: PlatformPermission[] = [
  'admin:orgs:read',
  'admin:users:read',
  'admin:orgs:suspend',
  'admin:users:suspend',
  'admin:verification:decide',
  'admin:products:moderate',
  'admin:rfqs:review',
  'admin:reports:handle',
  'admin:jobs:read',
  'admin:jobs:requeue',
  'admin:audit:read',
];

export const PLATFORM_ROLE_PERMISSIONS: Record<PlatformRole, ReadonlySet<PlatformPermission>> = {
  super_admin: new Set<PlatformPermission>(PLATFORM_PERMISSIONS),
  ops_admin: new Set<PlatformPermission>(OPS),
};

export interface OrgCapabilities {
  isBuyer: boolean;
  isSupplier: boolean;
}

export interface PermissionSubject {
  /** Roles in the caller's active org; empty if no active org. */
  orgRoles: readonly OrgRole[];
  org?: OrgCapabilities | undefined;
  platformRole?: PlatformRole | undefined;
  /** Authenticator assurance level from the JWT; platform permissions need aal2. */
  aal?: 'aal1' | 'aal2' | undefined;
}

export function isPlatformPermission(p: Permission): p is PlatformPermission {
  return p.startsWith('admin:');
}

export function hasPermission(subject: PermissionSubject, permission: Permission): boolean {
  if (isPlatformPermission(permission)) {
    if (!subject.platformRole || subject.aal !== 'aal2') return false;
    return PLATFORM_ROLE_PERMISSIONS[subject.platformRole].has(permission);
  }
  if (!subject.org) return false;
  if (BUYER_PERMISSIONS.has(permission) && !subject.org.isBuyer) return false;
  if (SUPPLIER_PERMISSIONS.has(permission) && !subject.org.isSupplier) return false;
  return subject.orgRoles.some((role) => ORG_ROLE_PERMISSIONS[role].has(permission));
}

export function permissionsFor(subject: PermissionSubject): Permission[] {
  return [...ORG_PERMISSIONS, ...PLATFORM_PERMISSIONS].filter((p) => hasPermission(subject, p));
}
