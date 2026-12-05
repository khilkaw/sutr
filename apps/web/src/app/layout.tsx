import type { Metadata } from 'next';
import type { ReactNode } from 'react';
import { fontVariables } from './fonts';
import './globals.css';

export const metadata: Metadata = {
  title: { default: 'Sutr: Business, Connected', template: '%s | Sutr' },
  description: 'Find verified industrial suppliers in Pune, raise RFQs and compare quotations.',
};

export default function RootLayout({ children }: { children: ReactNode }) {
  return (
    // Light theme pinned until screens are checked in dark; the dark tokens are ready in @sutr/ui/tokens.css.
    <html lang="en-IN" data-theme="light" className={fontVariables}>
      <body className="min-h-dvh bg-bg font-sans text-ink antialiased">{children}</body>
    </html>
  );
}
