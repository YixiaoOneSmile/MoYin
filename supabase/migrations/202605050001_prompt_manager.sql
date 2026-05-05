create extension if not exists "pgcrypto";

create table if not exists public.prompt_categories (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade default auth.uid(),
  name text not null,
  symbol text not null default 'folder',
  color_hex text not null default '#7A6FF0',
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.prompts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade default auth.uid(),
  category_id uuid references public.prompt_categories(id) on delete set null,
  title text not null,
  content text not null,
  note text not null default '',
  tags text[] not null default '{}',
  is_favorite boolean not null default false,
  use_count integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists prompt_categories_user_sort_idx on public.prompt_categories (user_id, sort_order, name);
create index if not exists prompts_user_category_idx on public.prompts (user_id, category_id, updated_at desc);
create index if not exists prompts_user_favorite_idx on public.prompts (user_id, is_favorite, use_count desc);

alter table public.prompt_categories enable row level security;
alter table public.prompts enable row level security;

create policy "Users can read own prompt categories"
  on public.prompt_categories for select
  using (auth.uid() = user_id);

create policy "Users can create own prompt categories"
  on public.prompt_categories for insert
  with check (auth.uid() = user_id);

create policy "Users can update own prompt categories"
  on public.prompt_categories for update
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

create policy "Users can delete own prompt categories"
  on public.prompt_categories for delete
  using (auth.uid() = user_id);

create policy "Users can read own prompts"
  on public.prompts for select
  using (auth.uid() = user_id);

create policy "Users can create own prompts"
  on public.prompts for insert
  with check (auth.uid() = user_id);

create policy "Users can update own prompts"
  on public.prompts for update
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

create policy "Users can delete own prompts"
  on public.prompts for delete
  using (auth.uid() = user_id);

create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists prompt_categories_set_updated_at on public.prompt_categories;
create trigger prompt_categories_set_updated_at
  before update on public.prompt_categories
  for each row
  execute function public.set_updated_at();

drop trigger if exists prompts_set_updated_at on public.prompts;
create trigger prompts_set_updated_at
  before update on public.prompts
  for each row
  execute function public.set_updated_at();
