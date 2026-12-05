# ADR 012: Private Supabase Storage, signed URLs, quarantine and malware scan

- Status: Accepted (founder, 2026-12-05, PR 1)
- Date: 2026-12-05
- Deciders: Akhil Kawle (founder), engineering lead (to be named)
- Plan reference: delivery plan 1.3 (ADR 012), Sprint 2, 5.1; business plan 7.9, Scenario F

## Context

RFQ drawings, quotations and verification documents are confidential. Vercel Functions accept request bodies up to
4.5 MB, so uploads cannot pass through the API.

## Decision

1. **Buckets** (all in the Mumbai project):
   - `quarantine` (private): every upload lands here first.
   - `private-docs` (private): verification documents, RFQ, quotation and message attachments.
   - `public-media` (public read): product images and public spec sheets, only after scan and only for published
     products.
2. **Upload flow:**
   1. Client calls `POST /api/v1/files` with purpose, name, size and MIME type. The API checks permission for that
      purpose, the allowlist (PDF, PNG, JPEG, WebP, DWG/DXF/STEP for drawings, XLSX/CSV for imports) and size limits
      (images 10 MB, documents 25 MB, drawings 50 MB), creates a `files` row (`pending_upload`), and returns a signed
      upload URL for `quarantine/{orgId}/{fileId}` (valid 2 hours, single object).
   2. Browser uploads directly to Storage.
   3. Client calls `POST /api/v1/files/{id}/complete`; the API verifies the object exists and size matches, sets
      `uploaded` and enqueues `file_scan`.
   4. The scan handler checks magic bytes against the declared type, scans for malware, re-encodes images (strips EXIF
      and payloads), moves the object to its destination bucket and sets `clean` (or `infected` / `rejected`).
   5. Files can be attached to an RFQ, quotation or message only when `clean`.
3. **Malware scanning:** ClamAV running on the optional Railway worker, or a scanning API if the worker is not yet
   needed. Decided in Sprint 2 by cost; until then uploads stay in quarantine and are not downloadable.
4. **Downloads:** `GET /api/v1/files/{id}/download` runs the policy for the parent object (RFQ recipient, quotation
   buyer or owner, conversation participant, admin with audited reason) and returns a signed URL valid 5 minutes with
   `Content-Disposition: attachment`. Admin views of private documents write an audit event.
5. **Storage RLS:** `authenticated` and `anon` have no direct read or write on `quarantine` and `private-docs`;
   only signed URLs issued by the API work. `public-media` allows public read only.
6. Image thumbnails use Supabase image transformations on `public-media`.

## Consequences

- Large drawings never touch Vercel. Bucket paths are never shown to users.
- A file is unusable for seconds to minutes after upload while scanning; the UI shows "checking file".

## Revisit when

Scanning cost or latency is a problem, or customers require customer-managed encryption keys.
