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

La interfaz está completa y funciona con **datos de ejemplo en memoria**. La conexión a Supabase y a la IA real es la siguiente fase (ver [PLAN.md](PLAN.md)).

## Cómo correrla

```bash
flutter pub get
flutter run
```

Cuando exista el backend:

```bash
flutter run --dart-define=SUPABASE_URL=https://xxxx.supabase.co --dart-define=SUPABASE_ANON_KEY=xxxx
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
