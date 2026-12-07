

-- profiles: 1 a 1 con auth.users (modelo UserProfile)
create table public.profiles (
  id          uuid primary key references auth.users on delete cascade,
  full_name   text,
  currency    text not null default 'COP',
  language    text check (language in ('es', 'en')),  -- null = idioma del teléfono
  created_at  timestamptz not null default now()
);

-- categories (modelo Category: icon = iconKey, color = '#rrggbb')
create table public.categories (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null default auth.uid() references auth.users on delete cascade,
  name        text not null,
  icon        text not null default 'tag',
  color       text not null default '#8a8173',
  is_default  boolean not null default false,
  created_at  timestamptz not null default now(),
  unique (user_id, name)
);

-- expenses (modelo Expense)
create table public.expenses (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null default auth.uid() references auth.users on delete cascade,
  category_id   uuid references public.categories on delete set null,
  amount        numeric(12,2) not null check (amount > 0),
  spent_at      date not null default current_date,
  merchant      text,
  note          text,
  receipt_path  text,                -- ruta en el bucket 'receipts'
  origin        text not null default 'manual' check (origin in ('manual','ocr')),
  latitude      double precision check (latitude between -90 and 90),     -- dónde fue el gasto
  longitude     double precision check (longitude between -180 and 180),
  created_at    timestamptz not null default now()
);
create index expenses_user_spent_idx on public.expenses (user_id, spent_at desc);

-- budgets: fuera del MVP, se deja creada
create table public.budgets (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null default auth.uid() references auth.users on delete cascade,
  category_id   uuid references public.categories on delete cascade,
  month         date not null,       -- primer día del mes
  limit_amount  numeric(12,2) not null check (limit_amount > 0),
  unique (user_id, category_id, month)
);

-- chat_messages (modelo ChatMessage)
create table public.chat_messages (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null default auth.uid() references auth.users on delete cascade,
  role        text not null check (role in ('user','assistant')),
  content     text not null,
  created_at  timestamptz not null default now()
);
create index chat_messages_user_created_idx on public.chat_messages (user_id, created_at);

-- ---------- Seguridad: Row Level Security ----------
-- Cada usuario solo ve y modifica sus propias filas.

alter table public.profiles      enable row level security;
alter table public.categories    enable row level security;
alter table public.expenses      enable row level security;
alter table public.budgets       enable row level security;
alter table public.chat_messages enable row level security;

create policy "perfil propio: leer"       on public.profiles for select using ((select auth.uid()) = id);
create policy "perfil propio: actualizar" on public.profiles for update using ((select auth.uid()) = id) with check ((select auth.uid()) = id);

create policy "categorias propias" on public.categories
  for all using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);

create policy "gastos propios" on public.expenses
  for all using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);

create policy "presupuestos propios" on public.budgets
  for all using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);

create policy "mensajes propios" on public.chat_messages
  for all using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);

-- ---------- Trigger: al registrarse un usuario ----------
-- Crea su perfil (con el nombre enviado en signUp como data: {full_name})
-- y sus 7 categorías por defecto (mismos íconos y colores que mock_seed.dart).

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, full_name)
  values (new.id, coalesce(new.raw_user_meta_data ->> 'full_name', ''));

  insert into public.categories (user_id, name, icon, color, is_default) values
    (new.id, 'Comida',     'food',   '#e2512b', true),
    (new.id, 'Transporte', 'bus',    '#3a6ea5', true),
    (new.id, 'Hogar',      'home',   '#2f6b4f', true),
    (new.id, 'Ocio',       'game',   '#e0a526', true),
    (new.id, 'Salud',      'health', '#c2416b', true),
    (new.id, 'Educación',  'study',  '#6b4fa0', true),
    (new.id, 'Otros',      'tag',    '#8a8173', true);

  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ---------- Resumen mensual (panel y asistente) ----------
-- Uso desde Flutter: supabase.rpc('monthly_summary', params: {'p_month': '2026-12-01'})

create or replace function public.monthly_summary(p_month date)
returns table (category_id uuid, category_name text, total numeric)
language sql
stable
security invoker
set search_path = ''
as $$
  select e.category_id, c.name, sum(e.amount)
  from public.expenses e
  left join public.categories c on c.id = e.category_id
  where e.user_id = auth.uid()
    and e.spent_at >= date_trunc('month', p_month)::date
    and e.spent_at <  (date_trunc('month', p_month) + interval '1 month')::date
  group by e.category_id, c.name
  order by 3 desc;
$$;

-- ---------- Storage: fotos de recibos ----------
-- Bucket privado 'receipts'; cada usuario solo usa su carpeta {user_id}/archivo.jpg

insert into storage.buckets (id, name, public)
values ('receipts', 'receipts', false)
on conflict (id) do nothing;

create policy "recibos propios: leer" on storage.objects for select to authenticated
  using (bucket_id = 'receipts' and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy "recibos propios: subir" on storage.objects for insert to authenticated
  with check (bucket_id = 'receipts' and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy "recibos propios: borrar" on storage.objects for delete to authenticated
  using (bucket_id = 'receipts' and (storage.foldername(name))[1] = (select auth.uid())::text);
