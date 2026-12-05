import { publicEnv } from '../env';

export default function HomePage() {
  return (
    <main className="mx-auto flex min-h-dvh max-w-3xl flex-col justify-center gap-6 px-6">
      <p className="text-sm font-semibold uppercase tracking-wide text-brand-600">Sutr</p>
      <h1 className="font-display text-4xl font-bold tracking-tight">Business, Connected</h1>
      <p className="text-lg text-slate-600">
        A marketplace for Pune&apos;s industrial suppliers and buyers: find suppliers, raise RFQs
        and compare quotations in one place.
      </p>
      <p className="text-sm text-slate-500">Private pilot in preparation.</p>
      {publicEnv.NEXT_PUBLIC_APP_ENV !== 'production' && (
        <p className="w-fit rounded bg-amber-100 px-2 py-1 text-xs font-medium text-amber-900">
          Environment: {publicEnv.NEXT_PUBLIC_APP_ENV}
        </p>
      )}
    </main>
  );
}
