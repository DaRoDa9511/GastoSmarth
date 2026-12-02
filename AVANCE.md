# Avance de GastoSmart

Fecha: 2 de diciembre de 2026

**En resumen:** las pantallas están hechas y se pueden usar con datos de ejemplo. Faltan la base de datos y la IA real.

## Avance del MVP

| # | Función | Estado | Qué hay hoy | Qué falta |
|---|---|---|---|---|
| 1 | Registro e inicio de sesión | Parcial | Pantallas y validaciones; acceso simulado | Cuentas reales y sesión que se mantenga al cerrar la app |
| 2 | Gastos | Parcial | Crear, ver, editar y borrar, en memoria | Guardarlos en Supabase |
| 3 | Categorías | Parcial | 7 por defecto; crear, editar y borrar, en memoria | Guardarlas en Supabase |
| 4 | Escaneo de recibo | Parcial | Pantalla y flujo; el resultado es inventado | Que la IA lea la foto y guardar la imagen |
| 5 | Panel de resumen | Hecho con datos de ejemplo | Totales, gráficas y filtro por mes | Usar datos reales |
| 6 | Asistente | Parcial | Chat con respuestas por reglas, sin IA | IA real e historial guardado |
| 7 | Seguridad de datos | Sin empezar | Diseño descrito en PLAN.md | Reglas RLS en Supabase y prueba |

## Qué se probó

| Prueba | Resultado |
|---|---|
| `flutter analyze` | Sin problemas |
| `flutter test` | 12 pruebas de lógica pasan |
| Registro, login, inicio, lista, detalle, chat y crear gasto | Funcionan en el navegador, tamaño celular |
| Formulario de edición, perfil y hoja de nueva categoría | Abren bien; no se probó guardar |
| Borrar gasto, deshacer y borrar categoría | Sin probar |
| Elegir o tomar una foto real | Sin probar |
| Android e iOS | Sin probar |

## Problemas conocidos

- Los datos se pierden al cerrar la app.
- En iOS faltan los permisos de cámara y fotos.
- Cambiar la moneda solo cambia el símbolo; no convierte los montos.
- Los datos de ejemplo usan pesos colombianos (COP). Falta que el equipo confirme la moneda.

## Siguientes pasos

1. Probar la app en un emulador o celular Android.
2. Crear el proyecto de Supabase, las tablas y las reglas de seguridad.
3. Conectar el inicio de sesión, los gastos y las categorías.
4. Conectar la IA: lectura de recibos y asistente.
5. Corregir errores, generar el APK y grabar la demo.
