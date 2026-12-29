-- Cofre de Senhas - estrutura do banco (Supabase)
-- Como usar: Supabase > SQL Editor > New query > cole tudo isto > Run.
-- Pode rodar mais de uma vez sem problema.

create table if not exists public.cofre_groups (
  id bigint generated always as identity primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  data text not null,
  created_at timestamptz not null default now()
);

create table if not exists public.cofre_entries (
  id bigint generated always as identity primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  group_id bigint references public.cofre_groups(id) on delete set null,
  data text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Guarda um texto de verificacao criptografado, para saber se a senha do cofre digitada esta correta.
create table if not exists public.cofre_meta (
  user_id uuid primary key default auth.uid() references auth.users(id) on delete cascade,
  data text not null,
  created_at timestamptz not null default now()
);

create index if not exists cofre_groups_user_idx on public.cofre_groups(user_id);
create index if not exists cofre_entries_user_idx on public.cofre_entries(user_id);

-- Seguranca: cada usuario so enxerga e altera as proprias linhas.
alter table public.cofre_groups enable row level security;
alter table public.cofre_entries enable row level security;
alter table public.cofre_meta enable row level security;

drop policy if exists cofre_groups_own on public.cofre_groups;
create policy cofre_groups_own on public.cofre_groups
  for all to authenticated
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists cofre_entries_own on public.cofre_entries;
create policy cofre_entries_own on public.cofre_entries
  for all to authenticated
  using (auth.uid() = user_id)
  with check (
    auth.uid() = user_id
    and (group_id is null or exists (
      select 1 from public.cofre_groups g where g.id = group_id and g.user_id = auth.uid()
    ))
  );

drop policy if exists cofre_meta_own on public.cofre_meta;
create policy cofre_meta_own on public.cofre_meta
  for all to authenticated
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

revoke all on public.cofre_groups from anon;
revoke all on public.cofre_entries from anon;
revoke all on public.cofre_meta from anon;
grant select, insert, update, delete on public.cofre_groups to authenticated;
grant select, insert, update, delete on public.cofre_entries to authenticated;
grant select, insert, update, delete on public.cofre_meta to authenticated;
