import { SetMetadata } from '@nestjs/common';
import type { Permission } from '@sutr/permissions';

export const IS_PUBLIC = 'sutr:isPublic';
export const IS_INTERNAL = 'sutr:isInternal';
export const REQUIRED_PERMISSION = 'sutr:permission';
export const SIGNED_IN = 'sutr:signedIn';

/** No sign-in needed. */
export const Public = () => SetMetadata(IS_PUBLIC, true);
/** Called by jobs or hooks with a shared secret; never by users. */
export const Internal = () => SetMetadata(IS_INTERNAL, true);
/** Any signed-in user, no org permission needed (for example GET /me). */
export const SignedIn = () => SetMetadata(SIGNED_IN, true);
/** The caller's active org membership must grant this permission (ADR 008). */
export const RequirePermission = (permission: Permission) =>
  SetMetadata(REQUIRED_PERMISSION, permission);
