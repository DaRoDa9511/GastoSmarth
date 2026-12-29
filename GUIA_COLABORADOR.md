# Guía para el colaborador: correr GastoSmart

Esta guía no tiene claves. Las credenciales (archivo `env.json` y la cuenta de prueba) te las pasa Danilo por un canal privado. **Nunca las subas a GitHub.**

## 1. Lo que necesitas instalado

| Herramienta | Versión | Cómo comprobar |
|---|---|---|
| Flutter | **3.50.1 o más nueva** (Dart 3.14) | `flutter --version` |
| Git | cualquiera | `git --version` |
| Chrome o un celular Android | — | `flutter devices` |

> Importante: el proyecto usa `package:material_ui`, que solo existe desde Flutter 3.50. Con una versión anterior no compila. Si tienes otra, actualiza con `flutter upgrade`.

## 2. Acceso al repositorio

1. Danilo te agrega como colaborador: GitHub → repositorio **GastoSmarth** → Settings → Collaborators → Add people.
2. Acepta la invitación que te llega al correo de GitHub.

## 3. Descargar el proyecto

```bash
git clone https://github.com/DaRoDa9511/GastoSmarth.git
cd GastoSmarth
git checkout feat/ia-extractos-idioma
flutter pub get
```

> La rama `feat/ia-extractos-idioma` tiene lo más nuevo (IA, mapa, SQLite). Cuando se una con `main`, usa `main`.

## 4. Conectar la app a la base de datos

1. Danilo te envía el archivo **`env.json`** (en privado).
2. Ponlo en la **raíz del proyecto**, al lado de `pubspec.yaml`.
3. Debe verse así (con los valores reales que te pasen):

```json
{
  "SUPABASE_URL": "https://xxxx.supabase.co",
  "SUPABASE_ANON_KEY": "sb_publishable_xxxx",
  "DB_PREFIX": "gs_",
  "CLOUDINARY_CLOUD_NAME": "",
  "CLOUDINARY_UPLOAD_PRESET": ""
}
```

`env.json` ya está en `.gitignore`: Git no lo sube aunque hagas `git add .`.

## 5. Correr la app

En Chrome:

```bash
flutter run -d chrome --dart-define-from-file=env.json
```

En un celular Android conectado por USB (con depuración USB activada):

```bash
flutter run --dart-define-from-file=env.json
```

> Sin `--dart-define-from-file=env.json` la app abre con **datos de ejemplo** (no se conecta a la base).

## 6. Iniciar sesión

- **Opción A:** usa la cuenta de prueba que te pasa Danilo (ya tiene gastos de ejemplo, ubicaciones en el mapa e historial del asistente).
- **Opción B:** crea tu propia cuenta en "Crear mi cuenta". Te llega un correo para confirmarla; después inicias sesión.

## 7. Comprobar que todo funciona

```bash
flutter analyze   # debe decir: No issues found!
flutter test      # debe decir: All tests passed!
```

En la app:

- **Inicio**: total del mes y gráfica.
- **Gastos**: lista. El botón del mapa (arriba) abre el **mapa OSM**.
- **Botón central**: escanear un recibo con IA.
- **Asistente**: pregúntale "¿en qué gasté más este mes?".
- **Sin internet**: aparece un aviso amarillo y se ven los datos guardados en SQLite.

## 8. Hacer tus propios commits

La rúbrica pide que **cada integrante tenga sus commits**. Configura tu nombre una vez:

```bash
git config user.name "Roberto Carlos Choquecallata Paco"
git config user.email "TU_USUARIO@users.noreply.github.com"
```

Trabaja en una rama tuya y súbela:

```bash
git checkout -b feat/nombre-de-tu-cambio
# ... cambios ...
git add .
git commit -m "feat: descripción corta del cambio"
git push -u origin feat/nombre-de-tu-cambio
```

Luego abre un Pull Request en GitHub y enlázalo en tu tarjeta de Trello.

## Problemas comunes

| Síntoma | Solución |
|---|---|
| `material_ui` no se encuentra | Flutter es anterior a 3.50 → `flutter upgrade` |
| La app muestra datos de ejemplo | Falta `--dart-define-from-file=env.json` o el archivo no está en la raíz |
| "Correo o contraseña incorrectos" | Revisa la cuenta, o confirma tu correo si la acabas de crear |
| El mapa no carga en el celular | El celular necesita internet (los mapas vienen de OpenStreetMap) |
