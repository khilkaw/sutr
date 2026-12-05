-- Storage buckets (ADR 012). No storage.objects policies are created for anon or authenticated on
-- the private buckets: files are reached only through short-lived signed URLs issued by the API.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('quarantine', 'quarantine', false, 52428800, null),
  ('private-docs', 'private-docs', false, 52428800, null),
  ('public-media', 'public-media', true, 10485760, array['image/png', 'image/jpeg', 'image/webp', 'application/pdf'])
on conflict (id) do update set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;
