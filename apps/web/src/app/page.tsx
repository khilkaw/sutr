import { publicEnv } from '../env';

export default function HomePage() {
  return (
    <main className="mx-auto flex min-h-dvh max-w-3xl flex-col justify-center gap-6 px-6">
      {/* eslint-disable-next-line @next/next/no-img-element -- static SVG logo, no optimisation needed */}
      <img
        src="/brand/sutr-logo.svg"
        alt="Sutr"
        width={145}
        height={48}
        className="h-12 w-auto self-start"
      />
      <h1 className="font-display text-display-lg text-ink">Business, connected.</h1>
      <p className="max-w-[65ch] text-body-lg text-ink-muted">
        A marketplace for Pune&apos;s industrial suppliers and buyers: find suppliers, raise RFQs
        and compare quotations in one place.
      </p>
      <p className="text-body-sm text-ink-subtle">Private pilot in preparation.</p>
      {publicEnv.NEXT_PUBLIC_APP_ENV !== 'production' && (
        <p className="w-fit rounded-sm bg-warning-soft px-2 py-1 text-caption text-warning">
          Environment: {publicEnv.NEXT_PUBLIC_APP_ENV}
        </p>
      )}
    </main>
  );
}
