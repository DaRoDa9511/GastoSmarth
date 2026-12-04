# GastoSmart

**Control de gastos personales con lectura de recibos e IA.** Tomas una foto del recibo, la app extrae el comercio, la fecha, el total y la categoría, y un asistente responde preguntas sobre tus gastos reales.

Proyecto final de Programación Móvil II.

## Funcionalidades

- Registro e inicio de sesión
- Registro de gastos manual o escaneando el recibo
- Categorías personalizables (color e ícono)
- Panel con total del mes, comparación contra el mes anterior, gráfica por categoría y últimos 6 meses
- Lista de gastos por día con búsqueda, filtros y deslizar para eliminar (con deshacer)
- Asistente conversacional que responde con los datos del usuario

## Stack

Flutter · Riverpod · go_router · Supabase (PostgreSQL, Auth, Storage, Edge Functions) · fl_chart · IA con visión

## Estado actual

La interfaz está completa. El **inicio de sesión, los gastos y las categorías** ya funcionan con Supabase cuando la app se ejecuta con credenciales; sin ellas usa **datos de ejemplo en memoria**. Faltan la IA real (escaneo y asistente). Ver [PLAN.md](PLAN.md).

## Base de datos

El esquema completo (tablas, reglas RLS, trigger de registro y bucket de recibos) está en [`supabase/schema.sql`](supabase/schema.sql). Para un proyecto nuevo: Supabase → SQL Editor → New query → pegar el archivo → Run.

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
