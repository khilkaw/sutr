import {
  type CanActivate,
  type ExecutionContext,
  ForbiddenException,
  Inject,
  Injectable,
  InternalServerErrorException,
  UnauthorizedException,
} from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import {
  hasPermission,
  PLATFORM_ROLES,
  type Permission,
  type PlatformRole,
} from '@sutr/permissions';
import { IS_INTERNAL, IS_PUBLIC, REQUIRED_PERMISSION, SIGNED_IN } from './decorators';
import { JwtVerifier } from './jwt-verifier';
import { MembershipService } from './membership.service';
import type { AuthContext, SutrRequest } from './request-context';

const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/**
 * Global guard, deny by default (ADR 008). Every route must declare exactly one of
 * @Public, @Internal, @SignedIn or @RequirePermission. A route with none is a programming error
 * and returns 500 so it is caught in tests rather than silently exposed.
 */
@Injectable()
export class AccessGuard implements CanActivate {
  constructor(
    @Inject(Reflector) private readonly reflector: Reflector,
    @Inject(JwtVerifier) private readonly jwt: JwtVerifier,
    @Inject(MembershipService) private readonly memberships: MembershipService,
  ) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const targets = [context.getHandler(), context.getClass()];
    const isPublic = this.reflector.getAllAndOverride<boolean>(IS_PUBLIC, targets);
    const isInternal = this.reflector.getAllAndOverride<boolean>(IS_INTERNAL, targets);
    const signedIn = this.reflector.getAllAndOverride<boolean>(SIGNED_IN, targets);
    const permission = this.reflector.getAllAndOverride<Permission | undefined>(
      REQUIRED_PERMISSION,
      targets,
    );

    // Internal routes check their own secret in the handler's guard; public routes need nothing.
    if (isPublic || isInternal) return true;
    if (!signedIn && !permission) {
      throw new InternalServerErrorException('Route has no access declaration');
    }

    const req = context.switchToHttp().getRequest<SutrRequest>();
    req.auth = await this.authenticate(req);
    if (!permission) return true;

    const auth = req.auth;
    if (auth.activeOrgId && !permission.startsWith('admin:')) {
      auth.membership = await this.memberships.find(auth.userId, auth.activeOrgId);
    }
    const allowed = hasPermission(
      {
        orgRoles: auth.membership?.roles ?? [],
        org: auth.membership
          ? { isBuyer: auth.membership.isBuyer, isSupplier: auth.membership.isSupplier }
          : undefined,
        platformRole: auth.platformRole,
        aal: auth.aal,
      },
      permission,
    );
    if (!allowed) throw new ForbiddenException();
    return true;
  }

  private async authenticate(req: SutrRequest): Promise<AuthContext> {
    const header = req.headers.authorization;
    if (!header?.startsWith('Bearer ')) throw new UnauthorizedException();
    let payload: Awaited<ReturnType<JwtVerifier['verify']>>;
    try {
      payload = await this.jwt.verify(header.slice('Bearer '.length));
    } catch {
      throw new UnauthorizedException();
    }
    if (typeof payload.sub !== 'string' || payload['role'] !== 'authenticated') {
      throw new UnauthorizedException();
    }
    const activeOrg = payload['active_org_id'];
    const platformRole = payload['platform_role'];
    return {
      userId: payload.sub,
      activeOrgId: typeof activeOrg === 'string' && UUID_RE.test(activeOrg) ? activeOrg : null,
      platformRole:
        typeof platformRole === 'string' &&
        (PLATFORM_ROLES as readonly string[]).includes(platformRole)
          ? (platformRole as PlatformRole)
          : undefined,
      aal: payload['aal'] === 'aal2' ? 'aal2' : 'aal1',
      claims: { ...payload, sub: payload.sub, role: 'authenticated' },
    };
  }
}
