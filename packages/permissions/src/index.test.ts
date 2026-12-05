import { describe, expect, it } from 'vitest';
import { hasPermission, ORG_ROLE_PERMISSIONS } from './index.js';

const both = { isBuyer: true, isSupplier: true };

describe('hasPermission', () => {
  it('lets buyer members create RFQs only in buyer orgs', () => {
    expect(hasPermission({ orgRoles: ['buyer_member'], org: both }, 'rfq:create')).toBe(true);
    expect(
      hasPermission(
        { orgRoles: ['buyer_member'], org: { isBuyer: false, isSupplier: true } },
        'rfq:create',
      ),
    ).toBe(false);
  });

  it('keeps supplier members away from buyer actions and member management', () => {
    const s = { orgRoles: ['supplier_member'] as const, org: both };
    expect(hasPermission(s, 'quotation:submit')).toBe(true);
    expect(hasPermission(s, 'rfq:award')).toBe(false);
    expect(hasPermission(s, 'org:members:manage')).toBe(false);
    expect(hasPermission(s, 'quotation:withdraw')).toBe(false);
  });

  it('reserves ownership transfer for owners', () => {
    expect(hasPermission({ orgRoles: ['admin'], org: both }, 'org:ownership:transfer')).toBe(false);
    expect(hasPermission({ orgRoles: ['owner'], org: both }, 'org:ownership:transfer')).toBe(true);
  });

  it('requires aal2 for platform permissions', () => {
    expect(
      hasPermission({ orgRoles: [], platformRole: 'ops_admin', aal: 'aal1' }, 'admin:orgs:read'),
    ).toBe(false);
    expect(
      hasPermission({ orgRoles: [], platformRole: 'ops_admin', aal: 'aal2' }, 'admin:orgs:read'),
    ).toBe(true);
    expect(
      hasPermission(
        { orgRoles: [], platformRole: 'ops_admin', aal: 'aal2' },
        'admin:taxonomy:write',
      ),
    ).toBe(false);
  });

  it('denies org permissions without an active org', () => {
    expect(hasPermission({ orgRoles: ['owner'] }, 'org:read')).toBe(false);
  });

  it('gives every role org:read', () => {
    for (const perms of Object.values(ORG_ROLE_PERMISSIONS))
      expect(perms.has('org:read')).toBe(true);
  });
});
