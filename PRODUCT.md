# Product

<!-- impeccable:product-schema 1 -->

## Platform

web

## Users

Two primary groups, served equally (confirmed by Akhil, 2026-12-05):

- **Suppliers and vendors** in the Pune industrial region (Pimpri-Chinchwad, Chakan): manufacturers, authorised
  distributors and dealers, stockists, industrial traders and fabricators. Their job: get found by relevant buyers,
  receive real enquiries and RFQs, send quotations and manage customers, without paying just to be visible.
- **Buyers** at small and medium manufacturers: owners, operations, purchase and maintenance managers, plant
  engineers, contractors, system integrators, and dealers buying from other vendors. Their job: find the right
  industrial product and a reliable supplier fast, raise RFQs, compare quotations side by side and manage procurement
  in one place.
- Internal admin and operations staff moderate suppliers, products and reported content.

## Product Purpose

Sutr is a trust-first industrial B2B marketplace for MRO and engineering components (working hypothesis:
hydraulics and pneumatics, pumps and valves, adjacent components; not yet locked). The MVP loop: a supplier creates a
business profile and adds products with category-specific specifications, a buyer discovers them and raises an RFQ,
relevant suppliers quote, the buyer compares and shortlists, both sides talk, and they record an order or continue
offline. Success is real buyers and suppliers completing that loop repeatedly.

## Positioning

Not another static business directory. Sutr competes on what older Indian B2B directories are known for doing badly:
useful free organic discovery instead of paid visibility, structured RFQs instead of irrelevant enquiries,
category-specific specs, side-by-side quotation comparison, buyer-controlled contact preferences, transparent
verification levels, and ranking by relevance and trust rather than subscription tier.

## Operating Context

- Launch: Pune suppliers and vendors first. The pilot is free for about a year, then paid. Nashik and other clusters
  come later.
- Four surfaces on one design system: public marketplace, buyer workspace, supplier workspace, admin console.
- Web-first and mobile-responsive. Search and RFQ creation must work well on a phone; uploads must work in mobile
  browsers. No native apps in the MVP.
- Every screen is designed for four device classes: phone, tablet (portrait and landscape), foldable (cover screen and
  unfolded, with two panes split at the hinge) and desktop web (Akhil, 2026-12-06).
- Light and dark themes for every screen (Akhil, 2026-12-06).
- Sign-in by phone or email OTP. Users act on behalf of an organisation, with roles.
- English only for the MVP (Akhil, 2026-12-05). Marathi or Hindi may come later.

## Capabilities and Constraints

- Supplier type (manufacturer, distributor, dealer, trader) is always shown so buyers can tell them apart.
- RFQ recipients see how many suppliers received an RFQ and how many have quoted: counts only, never names, prices or
  ranks.
- Online payment is optional, never mandatory.
- Out of MVP scope: native apps, auctions or complex bidding, escrow or wallets, credit, ERP integrations, AI
  recommendations, live inventory sync.
- Category taxonomy and paid plans are still undecided.
- Later phase, not MVP: bidding on RFQs and small-scale accounting for suppliers, both from the original pitch
  (proposed 2026-12-06, awaiting Akhil's confirmation).

## Brand Commitments

- Name: **Sutr**. Tagline: "Business, connected."
- Approved logo: the "Thread S" mark with a lowercase wordmark under a shirorekha bar. The logo SVGs and icons are in
  `apps/web/public/brand/` and `apps/web/src/app/`; colours, type and rules are in `DESIGN.md` and
  `packages/ui/src/tokens.css`.
- Voice: plain, direct and trustworthy; no hype, no inflated claims.

## Evidence on Hand

No customers, testimonials, reviews, case studies, verified suppliers, prices or transaction data exist yet. Never
fabricate them. Seed or demo content must be labelled "Sample data".

## Product Principles

1. Trust over visibility: verification, freshness and relevance decide what buyers see, not who pays.
2. Structure beats noise: specs, RFQs and quotations are structured so comparison is easy.
3. Both sides matter: every flow must make sense for the buyer and the supplier.
4. Respect people's time and privacy: buyers control contact, nobody is spammed.
5. Works on the factory floor: fast, clear and usable on a phone.

## Accessibility & Inclusion

Target WCAG 2.2 AA where practical: keyboard navigation, visible focus, semantic HTML, labelled inputs, accessible
dialogs and menus, and screen-reader-friendly tables and comparison layouts.
