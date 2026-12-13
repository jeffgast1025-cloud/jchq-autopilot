-- Jeff Creates HQ database (Supabase). Run once in the Supabase SQL editor.
-- One table holds every HQ document, keyed by its path ("postq/abc", "rbx/studio/tasks/t1"), the same shape the
-- page used inside Claude, so the HQ code runs unchanged through web/backend.js.
create table if not exists public.docs (
  path       text primary key,
  coll       text not null,
  id         text not null,
  data       jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);
create index if not exists docs_coll on public.docs (coll);
create index if not exists docs_coll_t on public.docs (coll, ((data->>'t')));

-- Only the owner (and the agent runner's service key, which bypasses RLS) can read or write anything.
create table if not exists public.owners (email text primary key);
alter table public.docs enable row level security;
alter table public.owners enable row level security;
drop policy if exists owner_all on public.docs;
create policy owner_all on public.docs for all to authenticated
  using (exists (select 1 from public.owners o where o.email = auth.jwt()->>'email'))
  with check (exists (select 1 from public.owners o where o.email = auth.jwt()->>'email'));

-- Live updates for the page
alter publication supabase_realtime add table public.docs;

-- Uploaded videos / images (Post Hub). Private bucket, signed URLs.
insert into storage.buckets (id, name, public) values ('assets', 'assets', false) on conflict do nothing;
drop policy if exists owner_assets on storage.objects;
create policy owner_assets on storage.objects for all to authenticated
  using (bucket_id = 'assets' and exists (select 1 from public.owners o where o.email = auth.jwt()->>'email'))
  with check (bucket_id = 'assets' and exists (select 1 from public.owners o where o.email = auth.jwt()->>'email'));

-- Add Jeff as the owner (edit the email):
-- insert into public.owners values ('you@example.com');
