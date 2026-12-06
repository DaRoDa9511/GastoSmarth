# GastoSmart

**Control de gastos personales con lectura de recibos e IA.** Tomas una foto del recibo, la app extrae el comercio, la fecha, el total y la categoría, y un asistente responde preguntas sobre tus gastos reales.

Proyecto final de Programación Móvil II.

## Funcionalidades

- Registro e inicio de sesión
- Registro de gastos manual o escaneando el recibo
- Categorías personalizables (color e ícono)
- Panel con total del mes, comparación contra el mes anterior, gráfica por categoría y últimos 6 meses
- Lista de gastos por día con búsqueda, filtros y deslizar para eliminar (con deshacer)
- Asistente conversacional que responde con los datos del usuario (guarda el historial)
- Extractos en PDF y CSV (Excel) de lo que esté filtrado en Gastos
- 19 monedas (17 de Latinoamérica, USD y EUR), cada una con su símbolo y separadores
- Español e inglés: se elige en Perfil (por defecto, el idioma del teléfono); también cambia el idioma del asistente

## Stack

Flutter · Riverpod · go_router · Supabase (PostgreSQL, Auth, Storage, Edge Functions) · fl_chart · IA con visión

## Estado actual

La app funciona completa con Supabase: **inicio de sesión, gastos, categorías, perfil, fotos de recibos (Storage), escaneo con IA y asistente con IA**. Sin credenciales usa **datos de ejemplo en memoria**. Ver [PLAN.md](PLAN.md).

## Base de datos

El esquema completo (tablas, reglas RLS, trigger de registro y bucket de recibos) está en [`supabase/schema.sql`](supabase/schema.sql). Para un proyecto nuevo: Supabase → SQL Editor → New query → pegar el archivo → Run.

**Proyecto compartido (el que usamos ahora):** las tablas llevan el prefijo `gs_` para no mezclarse con las de otra app. El esquema está en [`supabase/schema_compartido.sql`](supabase/schema_compartido.sql) (tablas `gs_*`, RLS, función `gs_bootstrap` y bucket privado `gs-receipts`). En `env.json` se pone `"DB_PREFIX": "gs_"`.

**IA (Edge Functions)** en [`supabase/functions`](supabase/functions):

- `gs-scan-receipt`: lee la foto subida al bucket y devuelve comercio, fecha, total y categoría.
- `gs-assistant-chat`: responde preguntas usando los gastos del usuario y guarda la conversación.

Las dos usan el secreto `GEMINI_API_KEY` si existe; si no, `ANTHROPIC_API_KEY` (Claude). Se puede forzar con `LLM_PROVIDER=gemini|claude`.

## Cómo correrla

Con datos de ejemplo (sin backend):

```bash
flutter pub get
flutter run
```

Con Supabase:

1. Copia `env.example.json` como `env.json` (este archivo no se sube a GitHub).
2. Pon la **Project URL** y la **publishable key** (Supabase → Project Settings → API Keys).
3. Ejecuta:

```bash
flutter run --dart-define-from-file=env.json
```

## Pruebas

```bash
flutter analyze
flutter test
```
## Tablero Trello
https://trello.com/b/agXV1ukW/gastosmart

## Autores

- Integrante 1 — Danilo Romero Daza
- Integrante 2 — Roberto Carlos Choquecallata Paco
