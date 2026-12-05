---
name: Sutr
description: Business, connected. A trust-first industrial B2B marketplace for Pune suppliers and buyers.
colors:
  brand-navy: '#0F1D2D'
  brand-teal: '#17B89C'
  teal-highlight: '#6EE7C7'
  teal-hover: '#13A58B'
  teal-ink: '#0C7D69'
  teal-ink-deep: '#0A6F5E'
  teal-wash: '#E3F7F2'
  canvas: '#F5F7F8'
  surface: '#FFFFFF'
  surface-sunken: '#EEF2F4'
  hairline: '#E2E8EC'
  outline: '#7D8C9B'
  ink: '#142536'
  ink-muted: '#4B5D70'
  ink-subtle: '#617386'
  success: '#1E7A3C'
  success-soft: '#E5F5EA'
  warning: '#8A5100'
  warning-soft: '#FFF3D6'
  danger: '#C2311C'
  danger-soft: '#FDE8E4'
  info: '#1F57C3'
  info-soft: '#E8EFFC'
typography:
  display-xl:
    fontFamily: 'Anek Latin, Nirmala UI, system-ui, sans-serif'
    fontSize: '56px'
    fontWeight: 700
    lineHeight: '60px'
    letterSpacing: '-0.02em'
  display-lg:
    fontFamily: 'Anek Latin, Nirmala UI, system-ui, sans-serif'
    fontSize: '44px'
    fontWeight: 700
    lineHeight: '48px'
    letterSpacing: '-0.015em'
  h1:
    fontFamily: 'Anek Latin, Nirmala UI, system-ui, sans-serif'
    fontSize: '34px'
    fontWeight: 700
    lineHeight: '40px'
    letterSpacing: '-0.01em'
  h2:
    fontFamily: 'Anek Latin, Nirmala UI, system-ui, sans-serif'
    fontSize: '26px'
    fontWeight: 650
    lineHeight: '32px'
  h3:
    fontFamily: 'Anek Latin, Nirmala UI, system-ui, sans-serif'
    fontSize: '20px'
    fontWeight: 650
    lineHeight: '26px'
  h4:
    fontFamily: 'Noto Sans, system-ui, sans-serif'
    fontSize: '17px'
    fontWeight: 600
    lineHeight: '24px'
  body-lg:
    fontFamily: 'Noto Sans, system-ui, sans-serif'
    fontSize: '18px'
    fontWeight: 400
    lineHeight: '28px'
  body:
    fontFamily: 'Noto Sans, system-ui, sans-serif'
    fontSize: '16px'
    fontWeight: 400
    lineHeight: '24px'
  body-sm:
    fontFamily: 'Noto Sans, system-ui, sans-serif'
    fontSize: '14px'
    fontWeight: 400
    lineHeight: '20px'
  label:
    fontFamily: 'Noto Sans, system-ui, sans-serif'
    fontSize: '14px'
    fontWeight: 600
    lineHeight: '20px'
  caption:
    fontFamily: 'Noto Sans, system-ui, sans-serif'
    fontSize: '12px'
    fontWeight: 500
    lineHeight: '16px'
  overline:
    fontFamily: 'Noto Sans, system-ui, sans-serif'
    fontSize: '12px'
    fontWeight: 600
    lineHeight: '16px'
    letterSpacing: '0.06em'
  price:
    fontFamily: 'Noto Sans, system-ui, sans-serif'
    fontSize: '16px'
    fontWeight: 650
    lineHeight: '24px'
    fontFeature: 'tnum'
  mono:
    fontFamily: 'JetBrains Mono, ui-monospace, monospace'
    fontSize: '13px'
    fontWeight: 500
    lineHeight: '20px'
rounded:
  xs: '4px'
  sm: '6px'
  md: '8px'
  lg: '12px'
  xl: '16px'
  2xl: '24px'
  pill: '999px'
spacing:
  '1': '4px'
  '2': '8px'
  '3': '12px'
  '4': '16px'
  '6': '24px'
  '8': '32px'
  '12': '48px'
  '16': '64px'
  control-sm: '32px'
  control-md: '40px'
  control-lg: '48px'
  header: '64px'
  content-max: '1280px'
components:
  button-primary:
    backgroundColor: '{colors.brand-teal}'
    textColor: '{colors.brand-navy}'
    typography: '{typography.label}'
    rounded: '{rounded.md}'
    padding: '0 16px'
    height: '{spacing.control-md}'
  button-primary-hover:
    backgroundColor: '{colors.teal-hover}'
    textColor: '{colors.brand-navy}'
  button-secondary:
    backgroundColor: '{colors.surface}'
    textColor: '{colors.ink}'
    typography: '{typography.label}'
    rounded: '{rounded.md}'
    padding: '0 16px'
    height: '{spacing.control-md}'
  button-secondary-hover:
    backgroundColor: '{colors.surface-sunken}'
  button-ghost:
    backgroundColor: 'transparent'
    textColor: '{colors.ink-muted}'
    typography: '{typography.label}'
    rounded: '{rounded.md}'
    padding: '0 16px'
    height: '{spacing.control-md}'
  button-ghost-hover:
    backgroundColor: '{colors.surface-sunken}'
    textColor: '{colors.ink}'
  button-danger:
    backgroundColor: '{colors.danger}'
    textColor: '{colors.surface}'
    typography: '{typography.label}'
    rounded: '{rounded.md}'
    padding: '0 16px'
    height: '{spacing.control-md}'
---

# Design System: Sutr

## Overview

**Creative North Star: "The Common Thread"**

Sutr means thread. The system is the thread that runs through a buyer's RFQ, a supplier's quotation and the
comparison between them: one calm, consistent line through work that is otherwise noisy. Brand navy is the ground,
brand teal is the thread itself, and everything else steps back so that specifications, quantities and prices read
first. The feel is a well-run purchase office, not a bazaar: plain, direct and trustworthy, with no hype.

Most surfaces are Operate surfaces (buyer and supplier workspaces, admin), so ambition shows as precision: dense but
calm tables, clear status, tabular numbers, one obvious next action. The public marketplace may carry more brand
(navy bands, the larger display sizes), but it shares the same tokens and components. The canvas is a cool off-white
(never pure white at page level) and surfaces are white cards separated by hairlines rather than heavy shadows.

The MVP is English only. The Devanagari faces and type sizes stay in the system so Marathi and Hindi can follow
without a rework.

**Key Characteristics:**

- Navy ground, teal thread, cool neutral canvas.
- Teal fills always carry navy text.
- Flat, tonal surfaces; shadows only for things that float.
- Anek for headings, Noto Sans for everything people read and type.
- Numbers are tabular and aligned so quotations compare at a glance.

## Colors

A two-colour brand (navy and teal) on a cool, slightly blue-grey neutral ramp, with muted semantic colours for status.

### Primary

- **Brand Teal** (brand-teal): the thread. Primary buttons, the active tab or nav item, selected states, progress and
  the teal node in the logo. Hover and pressed use **Deep Teal** (teal-hover).
- **Teal Ink** (teal-ink): teal as text on light surfaces: links, "Request a quote" actions, eyebrows, focus rings.
  Brand teal itself is too light for text on white.
- **Teal Wash** (teal-wash) with **Deep Teal Ink** (teal-ink-deep): tinted backgrounds for selected rows, chips and
  category tiles, and the text that sits on them.

### Secondary

- **Brand Navy** (brand-navy): the ground. Text on teal fills, the logo mark, and inverse bands (hero, footer,
  tooltips) with white text. In dark theme it becomes the surface colour.

### Tertiary

- **Teal Highlight** (teal-highlight): a fill-only accent for small markers such as "Best value" and "New", and for
  highlights in charts and illustration. Always with navy text, never as text itself.

### Neutral

- **Canvas** (canvas): the page background.
- **Surface** (surface): cards, panels, header, inputs, dialogs.
- **Sunken Surface** (surface-sunken): table headers, filter rails, inset areas.
- **Hairline** (hairline): decorative dividers between rows, cards and sections.
- **Outline** (outline): input, checkbox and select borders; it meets 3:1 on every light surface.
- **Ink** (ink): headings and primary text. **Muted Ink** (ink-muted): secondary text and table cells.
  **Subtle Ink** (ink-subtle): captions, placeholders and meta on canvas and surface (use muted ink on sunken surfaces).

### Status

Success, warning, danger and info each have a strong colour for text and icons and a soft colour for backgrounds.
Warning text is brown (warning), never yellow. Status is never carried by colour alone: pair it with an icon or a word.

### Named Rules

**The Navy-on-Teal Rule.** Text and icons on any teal fill are brand navy. White on brand teal is about 2.5:1 and fails
WCAG AA; navy on teal passes.

**The One Thread Rule.** One primary (teal) action per view. Secondary actions use the secondary or ghost button.

**The Semantic-First Rule.** Code uses semantic tokens (`bg-surface`, `text-ink`, `bg-primary text-on-primary`,
`text-link`, `border-border`). The raw `navy-*` and `teal-*` ramps are for the rare case no semantic token fits.
Tailwind's default palette is switched off on purpose.

## Typography

**Display Font:** Anek Latin (with Anek Devanagari, Nirmala UI, system-ui)
**Body Font:** Noto Sans (with Noto Sans Devanagari, Nirmala UI, system-ui)
**Label/Mono Font:** JetBrains Mono, only for codes such as part numbers and RFQ references

**Character:** Anek is compact, slightly condensed and confident, with roots in Indian type design; it gives headings
presence without shouting. Noto Sans is neutral, very legible at small sizes on cheap phone screens, and shares a
family with the Devanagari face that comes later.

### Hierarchy

- **Display** (700, 56px and 44px): marketing heroes only.
- **Headline** (H1 700 34px, H2 650 26px, H3 650 20px, all Anek): page titles and section heads in the workspaces.
- **Title** (H4, Noto Sans 600 17px): card titles, dialog titles, table group heads.
- **Body** (Noto Sans 400; 18px lead, 16px default, 14px dense): running text, descriptions, table cells. Keep prose
  to about 65 to 75 characters a line.
- **Label** (Noto Sans 600 14px): buttons, form labels, tabs. **Caption** (500 12px) for meta, **Overline** (600 12px,
  0.06em tracking, uppercase) for eyebrows.
- **Price** (Noto Sans 650 16px, tabular figures): money and quantities in quotations and comparisons.

### Named Rules

**The Two-Family Rule.** Anek for headings (H1 to H3 and display), Noto Sans for everything people read, type or
scan. No third family; mono only for codes.

**The Tabular Rule.** Prices, quantities, counts and dates in tables use tabular figures (`tabular` class or the price
style) and are right-aligned, so columns compare at a glance.

## Layout

A 4px spacing grid (Tailwind's default spacing scale). Content sits in a container of up to 1280px with 24px side
padding on small screens. Controls come in three heights: 32px (dense tables and toolbars), 40px (default) and 48px
(primary actions on phones and in heroes). The app header is 64px.

Mobile first: search and RFQ creation must work one-handed on a phone, so primary actions on small screens use the
48px height and full width. Breakpoints are Tailwind's defaults (640, 768, 1024 and 1280px). Comparison tables scroll
horizontally inside their card on small screens rather than collapsing columns that buyers need to compare.

## Elevation & Depth

Depth is tonal first: canvas, then white surfaces, then sunken areas inside them, separated by hairlines. Shadows
are reserved for things that float above the page.

### Shadow Vocabulary

- **xs** (`0 1px 2px 0 #0E17260F`): a resting card that needs a touch of lift on canvas.
- **sm** (`0 1px 3px 0 #0E172614, 0 1px 2px -1px #0E172614`): sticky headers and toolbars.
- **md** (`0 6px 16px -4px #0E17261F, 0 2px 4px -2px #0E172614`): menus, popovers, hovered draggable items.
- **lg** (`0 16px 40px -8px #0E172633, 0 4px 8px -4px #0E17261A`): dialogs and sheets.

### Named Rules

**The Float-Only Rule.** If it does not float (menu, popover, dialog, sticky bar), it gets a hairline, not a shadow.

## Shapes

Gently rounded, never pill-shaped by default. Controls (buttons, inputs, selects) use 8px corners, cards and panels
12px, dialogs and sheets 16px, and small badges 4px or 6px. The full pill is only for status chips and avatar-like
counters. Borders are 1px.

The logo carries the brand's one piece of geometry: the "Thread S" mark, a single stroke with round caps and a teal
node, and the lowercase Anek wordmark under a shirorekha bar. Echo it with restraint (a teal node as a progress or
status dot), never as a repeated pattern.

## Components

### Buttons

Calm and decisive: one teal action, everything else quieter.

- **Shape:** gently rounded (8px), 40px tall by default, 16px side padding, label type.
- **Primary:** brand teal fill with navy text; deep teal on hover.
- **Secondary:** white surface with an outline-colour ring and ink text; sunken surface on hover.
- **Ghost:** no fill, muted ink text; sunken surface and ink text on hover. For toolbars and tertiary actions.
- **Danger:** danger fill with white text, for destructive confirmations only.
- **Focus:** a 2px teal ink outline, offset 2px, on every variant. **Disabled:** 50% opacity, no pointer events.

### Logo

- Use the SVGs in `apps/web/public/brand/`: `sutr-logo.svg` on light, `sutr-logo-on-dark.svg` on navy,
  `sutr-mark.svg` where space is tight, `sutr-logo-mono-ink.svg` for single-colour use.
- The favicon and app icons live in `apps/web/src/app/` (Next.js icon conventions).
- Never recolour, stretch, outline or re-typeset the logo, and keep clear space of at least the mark's teal node
  on every side.

## Do's and Don'ts

### Do:

- **Do** put navy text on every teal fill (buttons, highlight markers, selected chips).
- **Do** use teal ink, not brand teal, for teal text and links on light surfaces.
- **Do** use the semantic utilities (`bg-surface`, `text-ink`, `text-ink-muted`, `bg-primary`, `border-border`).
- **Do** use tabular, right-aligned figures for prices, quantities and counts.
- **Do** keep page backgrounds on canvas and content on white surfaces separated by hairlines.
- **Do** pair every status colour with an icon or a word.

### Don't:

- **Don't** put white text on brand teal or teal highlight.
- **Don't** use teal highlight as a text colour or for large areas.
- **Don't** reintroduce Tailwind's default palette (slate, blue, amber and so on) or the old placeholder blue,
  Inter or Space Grotesk.
- **Don't** add more than one primary teal button to a view.
- **Don't** add shadows to cards that do not float.
- **Don't** show fake verification badges, ratings, prices or testimonials; label seed content "Sample data".
