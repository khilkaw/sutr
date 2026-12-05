import {
  type ArgumentsHost,
  Catch,
  type ExceptionFilter,
  HttpException,
  HttpStatus,
  Logger,
} from '@nestjs/common';
import * as Sentry from '@sentry/nestjs';
import { ErrorCode, type ApiError } from '@sutr/contracts';
import type { Response } from 'express';
import type { SutrRequest } from './request-context';

const CODE_BY_STATUS: Record<number, string> = {
  400: ErrorCode.Validation,
  401: ErrorCode.Unauthenticated,
  403: ErrorCode.Forbidden,
  404: ErrorCode.NotFound,
  409: ErrorCode.Conflict,
  429: ErrorCode.RateLimited,
};

/** Every error leaves the API in the ApiError envelope with the request id (ADR 009). */
@Catch()
export class HttpExceptionFilter implements ExceptionFilter {
  private readonly logger = new Logger('HttpExceptionFilter');

  catch(exception: unknown, host: ArgumentsHost): void {
    const ctx = host.switchToHttp();
    const res = ctx.getResponse<Response>();
    const req = ctx.getRequest<SutrRequest>();
    const status =
      exception instanceof HttpException ? exception.getStatus() : HttpStatus.INTERNAL_SERVER_ERROR;

    let code: string = CODE_BY_STATUS[status] ?? ErrorCode.Internal;
    let message = status >= 500 ? 'Something went wrong' : 'Request failed';
    let details: unknown;
    if (exception instanceof HttpException && status < 500) {
      const body = exception.getResponse();
      if (typeof body === 'object' && body !== null) {
        const b = body as { code?: unknown; message?: unknown; details?: unknown };
        if (typeof b.code === 'string') code = b.code;
        if (typeof b.message === 'string') message = b.message;
        details = b.details;
      } else if (typeof body === 'string') {
        message = body;
      }
    }
    if (status >= 500) {
      Sentry.captureException(exception);
      this.logger.error(exception instanceof Error ? exception.stack : String(exception));
    }
    const payload: ApiError = { error: { code, message, details, requestId: req.id } };
    res.status(status).json(payload);
  }
}
