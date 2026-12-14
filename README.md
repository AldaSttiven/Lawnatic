# Launcher

Launcher Android en Flutter. Se compila en GitHub Actions; no hace falta SDK local.

## Flujo
1. Cambios en `lib/` o en `android/app/src/main/` → push a `main`.
2. GitHub Actions compila el APK (pestaña **Actions**).
3. Descarga el APK desde **Releases** en el celular e instálalo.
4. Ajustes → Apps → Apps predeterminadas → Pantalla de inicio → **Launcher**.

## Qué hace
- Reloj, buscador y cuadrícula con las apps instaladas.
- Toque: abre la app. Toque largo: info de la app.
- El botón atrás no cierra el launcher.

## Archivos clave
- `lib/main.dart` — UI.
- `android/app/src/main/kotlin/com/stvn/launcher/MainActivity.kt` — lista y abre apps (MethodChannel `stvn.launcher/apps`).
- `android/app/src/main/AndroidManifest.xml` — categoría `HOME` y `<queries>`.

## Notas
- El APK de release se firma con la llave de debug del template. Sirve para uso personal, no para Play Store.
- `.ci/debug.keystore` es una llave de debug fija (contraseña `android`) para que los APK nuevos se instalen encima del anterior. No la uses para nada que vaya a producción.
