'use client';
import { createBrowserClient } from '@supabase/ssr';
import { publicEnv } from '../../env';

/** Browser client: OTP sign-in and Realtime subscriptions only. Data goes through the API. */
export function createSupabaseBrowserClient() {
  return createBrowserClient(
    publicEnv.NEXT_PUBLIC_SUPABASE_URL,
    publicEnv.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY,
  );
}
