import {
  Anek_Devanagari,
  Anek_Latin,
  JetBrains_Mono,
  Noto_Sans,
  Noto_Sans_Devanagari,
} from 'next/font/google';

// Self-hosted at build time by next/font. The variables feed the font stacks in @sutr/ui/tokens.css.
// The MVP is English only, so only the Latin faces are preloaded; the Devanagari and mono faces load on first use.
const anekLatin = Anek_Latin({
  subsets: ['latin', 'latin-ext'],
  axes: ['wdth'],
  display: 'swap',
  variable: '--ff-anek-latin',
});
const notoSans = Noto_Sans({
  subsets: ['latin', 'latin-ext'],
  display: 'swap',
  variable: '--ff-noto-sans',
});
const anekDevanagari = Anek_Devanagari({
  subsets: ['devanagari'],
  axes: ['wdth'],
  display: 'swap',
  preload: false,
  variable: '--ff-anek-deva',
});
const notoSansDevanagari = Noto_Sans_Devanagari({
  subsets: ['devanagari'],
  display: 'swap',
  preload: false,
  variable: '--ff-noto-deva',
});
const jetbrainsMono = JetBrains_Mono({
  subsets: ['latin'],
  display: 'swap',
  preload: false,
  variable: '--ff-mono',
});

export const fontVariables = [
  anekLatin,
  notoSans,
  anekDevanagari,
  notoSansDevanagari,
  jetbrainsMono,
]
  .map((font) => font.variable)
  .join(' ');
