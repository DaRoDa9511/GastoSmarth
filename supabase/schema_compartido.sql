-- GastoSmart en un proyecto de Supabase COMPARTIDO con otra app.
--
-- Todo lleva el prefijo gs_ para no chocar con las tablas existentes,
-- y nada se relaciona con ellas (solo con auth.users).
-- No usa trigger en auth.users: la app llama a gs_bootstrap() al iniciar
-- sesión, que crea el perfil y las 7 categorías la primera vez.
--
-- La app se corre con "DB_PREFIX": "gs_" en env.json.
-- Para un proyecto solo de GastoSmart usa schema.sql (sin prefijo).

create table public.gs_profiles (
  id          uuid primary key references auth.users on delete cascade,
  full_name   text,
  currency    text not null default 'COP',
  language    text check (language in ('es', 'en')),  -- null = idioma del teléfono
  created_at  timestamptz not null default now()
);

create table public.gs_categories (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null default auth.uid() references auth.users on delete cascade,
  name        text not null,
  icon        text not null default 'tag',
  color       text not null default '#8a8173',
  is_default  boolean not null default false,
  created_at  timestamptz not null default now(),
  unique (user_id, name)
);

create table public.gs_expenses (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null default auth.uid() references auth.users on delete cascade,
  category_id   uuid references public.gs_categories on delete set null,
  amount        numeric(12,2) not null check (amount > 0),
  spent_at      timestamptz not null default now(),
  merchant      text,
  note          text,
  receipt_path  text,
  origin        text not null default 'manual' check (origin in ('manual','ocr')),
  latitude      double precision check (latitude between -90 and 90),     -- dónde fue el gasto
  longitude     double precision check (longitude between -180 and 180),
  created_at    timestamptz not null default now()
);
create index gs_expenses_user_spent_idx on public.gs_expenses (user_id, spent_at desc);
create index gs_expenses_category_idx on public.gs_expenses (category_id);

create table public.gs_budgets (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null default auth.uid() references auth.users on delete cascade,
  category_id   uuid references public.gs_categories on delete cascade,
  month         date not null,
  limit_amount  numeric(12,2) not null check (limit_amount > 0),
  unique (user_id, category_id, month)
);
create index gs_budgets_category_idx on public.gs_budgets (category_id);

create table public.gs_chat_messages (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null default auth.uid() references auth.users on delete cascade,
  role        text not null check (role in ('user','assistant')),
  content     text not null,
  created_at  timestamptz not null default now()
);
create index gs_chat_messages_user_created_idx on public.gs_chat_messages (user_id, created_at);

-- ---------- Seguridad ----------
alter table public.gs_profiles      enable row level security;
alter table public.gs_categories    enable row level security;
alter table public.gs_expenses      enable row level security;
alter table public.gs_budgets       enable row level security;
alter table public.gs_chat_messages enable row level security;

revoke all on public.gs_profiles, public.gs_categories, public.gs_expenses,
  public.gs_budgets, public.gs_chat_messages from anon;
grant select, insert, update, delete on public.gs_categories, public.gs_expenses,
  public.gs_budgets, public.gs_chat_messages to authenticated;
grant select, update on public.gs_profiles to authenticated;

create policy "gs perfil propio: leer" on public.gs_profiles
  for select to authenticated using ((select auth.uid()) = id);
create policy "gs perfil propio: actualizar" on public.gs_profiles
  for update to authenticated using ((select auth.uid()) = id) with check ((select auth.uid()) = id);
create policy "gs categorias propias" on public.gs_categories
  for all to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "gs gastos propios" on public.gs_expenses
  for all to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "gs presupuestos propios" on public.gs_budgets
  for all to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "gs mensajes propios" on public.gs_chat_messages
  for all to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);

-- ---------- Primer inicio de sesión ----------
-- Crea el perfil y, solo esa primera vez, las 7 categorías por defecto.
create or replace function public.gs_bootstrap()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := auth.uid();
  new_id uuid;
begin
  if uid is null then
    raise exception 'Sesión requerida';
  end if;

  insert into public.gs_profiles (id, full_name)
  select uid, coalesce(u.raw_user_meta_data ->> 'full_name', '')
  from auth.users u where u.id = uid
  on conflict (id) do nothing
  returning id into new_id;

  if new_id is not null then
    insert into public.gs_categories (user_id, name, icon, color, is_default) values
      (uid, 'Comida',     'food',   '#e2512b', true),
      (uid, 'Transporte', 'bus',    '#3a6ea5', true),
      (uid, 'Hogar',      'home',   '#2f6b4f', true),
      (uid, 'Ocio',       'game',   '#e0a526', true),
      (uid, 'Salud',      'health', '#c2416b', true),
      (uid, 'Educación',  'study',  '#6b4fa0', true),
      (uid, 'Otros',      'tag',    '#8a8173', true)
    on conflict (user_id, name) do nothing;
  end if;
end;
$$;
revoke all on function public.gs_bootstrap() from public, anon;
grant execute on function public.gs_bootstrap() to authenticated;

-- ---------- Resumen mensual ----------
create or replace function public.gs_monthly_summary(p_month date)
returns table (category_id uuid, category_name text, total numeric)
language sql
stable
security invoker
set search_path = ''
as $$
  select e.category_id, c.name, sum(e.amount)
  from public.gs_expenses e
  left join public.gs_categories c on c.id = e.category_id
  where e.user_id = (select auth.uid())
    and e.spent_at >= date_trunc('month', p_month)
    and e.spent_at <  date_trunc('month', p_month) + interval '1 month'
  group by e.category_id, c.name
  order by 3 desc;
$$;
revoke all on function public.gs_monthly_summary(date) from public, anon;
grant execute on function public.gs_monthly_summary(date) to authenticated;

-- ---------- Fotos de recibos (Storage) ----------
-- Bucket privado; cada usuario solo accede a su carpeta <user_id>/...
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('gs-receipts', 'gs-receipts', false, 8388608, array['image/jpeg','image/png','image/webp','image/heic'])
on conflict (id) do nothing;

create policy "gs receipts read own" on storage.objects for select to authenticated
  using (bucket_id = 'gs-receipts' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy "gs receipts insert own" on storage.objects for insert to authenticated
  with check (bucket_id = 'gs-receipts' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy "gs receipts update own" on storage.objects for update to authenticated
  using (bucket_id = 'gs-receipts' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy "gs receipts delete own" on storage.objects for delete to authenticated
  using (bucket_id = 'gs-receipts' and (storage.foldername(name))[1] = (select auth.uid())::text);

-- Edge Functions: supabase/functions/gs-scan-receipt y gs-assistant-chat.
-- Necesitan el secreto GEMINI_API_KEY o ANTHROPIC_API_KEY.
