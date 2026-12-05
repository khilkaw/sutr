import { clsx, type ClassValue } from 'clsx';
import { extendTailwindMerge } from 'tailwind-merge';

// Teach tailwind-merge the Sutr type scale (tokens.css), so text-label is read as a font size and
// does not knock out a colour such as text-on-primary.
const twMerge = extendTailwindMerge({
  extend: {
    theme: {
      text: [
        'display-xl',
        'display-lg',
        'h1',
        'h2',
        'h3',
        'h4',
        'body-lg',
        'body',
        'body-sm',
        'label',
        'caption',
        'overline',
        'deva-h2',
        'deva-body',
        'deva-sm',
        'mono',
        'price',
      ],
    },
  },
});

export function cn(...inputs: ClassValue[]): string {
  return twMerge(clsx(inputs));
}
