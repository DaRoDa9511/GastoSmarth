# GastoSmart — Plan de implementación

> Documento guía para el equipo **y para el agente de IA** que ayude a construir el proyecto.
> Antes de escribir código, el agente debe leer este archivo completo y respetar las reglas de la sección 2.

## 1. Resumen

**GastoSmart** es una app móvil en **Flutter** para controlar gastos personales:

- El usuario toma una **foto del recibo** y la IA extrae comercio, fecha, total y categoría.
- Los gastos se guardan en **Supabase** (PostgreSQL + Auth + Storage).
- Un **panel** muestra totales y gráficas por categoría y por mes.
- Un **asistente de IA** responde preguntas como "¿cuánto gasté en comida este mes?" usando los datos reales del usuario.

Proyecto final de Programación Móvil II, pensado también como **pieza de portafolio** (LinkedIn y Upwork): el código, el README y los commits deben verse profesionales.

## 2. Reglas para el agente

1. **El alcance es el MVP (sección 3).** No agregues funcionalidades "fuera del MVP" sin que el equipo lo pida.
2. **Nunca pongas claves secretas en la app.** En Flutter solo van `SUPABASE_URL` y la `anon key`, y se cargan desde `--dart-define` o un `.env` que está en `.gitignore`. La clave de la IA vive **solo** en las Edge Functions de Supabase (`supabase secrets set`).
3. **Row Level Security (RLS) activado en todas las tablas.** Cada política filtra por `auth.uid() = user_id`.
4. **Arquitectura por funcionalidad** (sección 5). No pongas lógica de datos dentro de los widgets: los widgets llaman a providers y los providers llaman a repositorios.
5. **Commits pequeños en español**, con formato *Conventional Commits*: `feat: ...`, `fix: ...`, `chore: ...`, `docs: ...`, `refactor: ...`.
6. **Una rama por tarjeta de Trello** (`feat/login`, `feat/scan-receipt`, ...) y merge a `main` mediante pull request revisado por el otro integrante.
7. Antes de cada commit corre `flutter analyze` y `flutter test`; deben pasar sin errores.
8. La UI está en **español e inglés**: todos los textos van en `lib/core/l10n/strings.dart` (nunca escritos directo en los widgets). Los nombres de código (clases, variables, tablas) van en **inglés**.
9. Si algo del plan no está claro o contradice el código existente, **pregunta** antes de inventar.

## 3. Alcance del MVP

| # | Funcionalidad | Listo cuando... |
|---|---|---|
| 1 | Registro e inicio de sesión | Se crea una cuenta con correo y contraseña y la sesión persiste al reabrir la app. |
| 2 | CRUD de gastos | Se puede crear, listar, editar y eliminar un gasto (monto, fecha, categoría, comercio, nota). |
| 3 | Categorías | Al registrarse el usuario recibe 7 categorías por defecto y puede crear las suyas. |
| 4 | Escaneo de recibo | Foto (cámara o galería) → Edge Function → formulario prellenado → el usuario confirma → se guarda con `origin = 'ocr'` y la imagen en Storage. |
| 5 | Panel | Total del mes, gráfica de torta por categoría, barras por mes y últimos 5 gastos, con selector de mes. |
| 6 | Asistente | Chat con historial guardado; responde usando un resumen de los gastos del usuario. |
| 7 | Seguridad | RLS probado: un usuario no puede leer los datos de otro. |

**Fuera del MVP:** presupuestos con alertas, exportar CSV/PDF, modo oscuro, varias monedas, gastos compartidos, notificaciones, login con Google.

## 4. Stack

| Capa | Elección |
|---|---|
| Framework | Flutter 3.50 (stable), Dart 3.14 — Material se importa con `package:material_ui/material_ui.dart` |
| Estado | `flutter_riverpod` 3 (`Notifier` / `AsyncNotifier`, sin generación de código) |
| Navegación | `go_router` 18 (`StatefulShellRoute` para las pestañas) |
| Backend | `supabase_flutter` (pendiente de agregar) |
| Gráficas | `fl_chart` |
| Íconos | `lucide_icons_flutter`, siempre a través de `AppIcons` (nunca directo) |
| Tipografía | `google_fonts`: Bricolage Grotesque (títulos), DM Sans (texto), IBM Plex Mono (montos) |
| Cámara/galería | `image_picker` |
| Fechas y moneda | `intl` + `Fmt` (formato colombiano `$ 12.500` hecho a mano: intl no trae `es_CO`) |
| IA | API con visión (Gemini u OpenAI, por definir) llamada desde Supabase Edge Functions (Deno/TypeScript) |

## 5. Estructura de carpetas

Cada funcionalidad tiene tres capas: `data/` (modelos + repositorio), `application/` (providers de Riverpod) y `presentation/` (pantallas y widgets).
Cada repositorio es una **interfaz** con una implementación `Mock...` en memoria. Para conectar Supabase se crea `Supabase...Repository` y se cambia **solo** el provider correspondiente (`authRepositoryProvider`, `expenseRepositoryProvider`, etc.).

```
lib/
  main.dart                     # fechas en español, ProviderScope (aquí se inicializará Supabase)
  app.dart                      # MaterialApp.router + tema + localización es-CO
  core/
    config/env.dart             # SUPABASE_URL / SUPABASE_ANON_KEY por --dart-define; useMockData
    mock/mock_seed.dart         # categorías por defecto + 6 meses de gastos de ejemplo
    router/app_router.dart      # rutas y redirección según sesión
    router/app_shell.dart       # barra inferior flotante con botón central de escaneo
    theme/                      # app_colors, app_typography, app_theme, app_icons
    utils/                      # formatters (Fmt), amount_input_formatter
  features/
    auth/        data/ (user_profile, auth_repository)  application/ (auth_controller)  presentation/ (splash, welcome, login, register)
    categories/  data/ (category, category_repository)  application/  presentation/ (categories_page + editor)
    expenses/    data/ (expense, expense_repository)    application/ (expenses_controller, mes seleccionado)  presentation/ (lista, formulario, detalle)
    dashboard/   application/ (insights: cálculos puros + monthSummaryProvider)  presentation/ (dashboard_page, charts)
    scan/        data/ (scan_repository)                presentation/ (scan_page)
    assistant/   data/ (chat_message, assistant_repository)  application/ (chat_controller)  presentation/ (assistant_page)
    profile/     presentation/ (profile_page)
  shared/widgets/               # receipt (zigzag, línea punteada, sello), logo, badges, estados vacíos
supabase/
  schema.sql                    # base propia de GastoSmart (sin prefijo)
  schema_compartido.sql         # base compartida: tablas gs_*, bucket gs-receipts (la que usamos)
  functions/
    _gs/llm.ts                  # cliente de IA común (Gemini o Claude)
    gs-scan-receipt/index.ts    # lee la foto del recibo
    gs-assistant-chat/index.ts  # asistente con los gastos del usuario
test/logic_test.dart            # formato, cálculos y asistente simulado
```

**Identidad visual:** la app se inspira en un recibo impreso. Papel cálido (`AppColors.paper`), tinta casi negra, acento tomate, bordes en zigzag (`ReceiptCard`), separadores punteados, montos en fuente monoespaciada y sellos inclinados ("ESCANEADO"). Nuevas pantallas deben reutilizar estos widgets en lugar de tarjetas genéricas de Material.

## 6. Base de datos (Supabase)

```sql
-- profiles: 1 a 1 con auth.users
create table profiles (
  id uuid primary key references auth.users on delete cascade,
  full_name text,
  currency text not null default 'COP',
  created_at timestamptz not null default now()
);

create table categories (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users on delete cascade,
  name text not null,
  icon text,
  color text,
  created_at timestamptz not null default now(),
  unique (user_id, name)
);

create table expenses (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users on delete cascade,
  category_id uuid references categories on delete set null,
  amount numeric(12,2) not null check (amount > 0),
  spent_at date not null default current_date,
  merchant text,
  note text,
  receipt_path text,               -- ruta en el bucket 'receipts'
  origin text not null default 'manual' check (origin in ('manual','ocr')),
  created_at timestamptz not null default now()
);

create table budgets (            -- fuera del MVP, se deja creada
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users on delete cascade,
  category_id uuid references categories on delete cascade,
  month date not null,             -- primer día del mes
  limit_amount numeric(12,2) not null check (limit_amount > 0),
  unique (user_id, category_id, month)
);

create table chat_messages (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users on delete cascade,
  role text not null check (role in ('user','assistant')),
  content text not null,
  created_at timestamptz not null default now()
);
```

**Además:**

- RLS en las 5 tablas con políticas `select/insert/update/delete` donde `auth.uid() = user_id` (en `profiles`, `auth.uid() = id`).
- Trigger `on auth.users insert` → crea el `profile` y las 7 categorías por defecto: Comida, Transporte, Hogar, Ocio, Salud, Educación, Otros.
- Bucket privado `receipts`; ruta `{user_id}/{uuid}.jpg`; política de Storage que solo permite a cada usuario su propia carpeta.
- Vista o función `monthly_summary(month)` que devuelva el total por categoría (la usan el panel y el asistente).

## 7. Edge Functions de IA

### `scan-receipt`
- **Entrada:** `{ "receipt_path": "..." }` con el JWT del usuario.
- Descarga la imagen de Storage y la envía al modelo con visión, pidiendo **solo JSON**:
  `{ "merchant": string|null, "date": "YYYY-MM-DD"|null, "total": number|null, "category": string|null }`.
- `category` debe ser una de las categorías del usuario; si no encaja, `"Otros"`.
- **Salida:** ese JSON. La app **no guarda** hasta que el usuario confirma en el formulario.

### `assistant-chat`
- **Entrada:** `{ "message": "..." }`.
- Arma el contexto con datos del usuario: totales por categoría de los últimos 3 meses y sus últimos 30 gastos. Nunca envía datos de otros usuarios.
- Prompt de sistema: asistente de finanzas personales que responde en el idioma de la app (español o inglés), breve, con cifras en la moneda del usuario, y que dice "no tengo ese dato" si no está en el contexto.
- Guarda el mensaje del usuario y la respuesta en `chat_messages`.

## 8. Pantallas

1. Splash → redirige según sesión.
2. Login / Registro.
3. Inicio (panel) con barra inferior: **Inicio · Gastos · Escanear (botón central) · Asistente · Perfil**.
4. Lista de gastos con filtro por mes y categoría; deslizar para eliminar.
5. Formulario de gasto (crear/editar).
6. Escanear → vista previa → "Analizando..." → formulario de confirmación prellenado.
7. Chat del asistente con sugerencias rápidas ("¿Cuánto gasté este mes?", "¿En qué gasto más?").
8. Perfil: nombre, moneda, idioma, gestionar categorías, cerrar sesión.

## 9. Fases y entregables

| Fase | Contenido | Responsable principal |
|---|---|---|
| 1. Planificación | Tema, MVP, Trello, GitHub, `flutter create`, estructura de carpetas, primer commit de cada integrante | Ambos |
| 2. Base y autenticación | Proyecto Supabase, migraciones, RLS, trigger, login/registro, router con redirección | Integrante 1 (datos), Integrante 2 (UI) |
| 3. Gastos | Modelos, repositorios, CRUD, categorías, panel con `fl_chart` | Ambos |
| 4. IA | Edge Functions `scan-receipt` y `assistant-chat`, pantallas de escaneo y chat | Integrante 1 (funciones), Integrante 2 (pantallas) |
| 5. Cierre | Pruebas, manejo de errores y estados vacíos, APK release, README con capturas y GIF, video demo | Ambos |

## 10. Definición de "terminado" (por tarjeta)

- [ ] Funciona en el emulador o dispositivo Android.
- [ ] Maneja estados de carga, vacío y error.
- [ ] `flutter analyze` sin errores.
- [ ] Sin claves ni secretos en el código.
- [ ] Pull request revisado por el otro integrante y tarjeta de Trello movida a "Hecho".

## 11. README final (para el portafolio)

Debe incluir: banner o logo, descripción en una línea, GIF de la app, funcionalidades, stack con badges, diagrama de arquitectura (Flutter → Supabase → Edge Function → IA), esquema de la base de datos, instrucciones para correrla (`--dart-define`), autores con enlaces a LinkedIn y una sección "Próximas mejoras".
