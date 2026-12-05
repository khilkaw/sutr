import { headers } from 'next/headers';
import { serverEnv } from '../env';
import { createSupabaseServerClient } from './supabase/server';

/**
 * Server-side call to the API with the caller's access token and the request id, so logs in web
 * and API share one correlation id (delivery plan 2.1).
 */
export async function apiFetch(path: string, init: RequestInit = {}): Promise<Response> {
  const supabase = await createSupabaseServerClient();
  const { data } = await supabase.auth.getSession();
  const requestId = (await headers()).get('x-request-id') ?? crypto.randomUUID();
  const h = new Headers(init.headers);
  h.set('x-request-id', requestId);
  if (data.session) h.set('authorization', `Bearer ${data.session.access_token}`);
  return fetch(`${serverEnv().API_ORIGIN}/api/v1${path}`, {
    ...init,
    headers: h,
    cache: 'no-store',
  });
}
