#!/usr/bin/env bash
# Publica la app: valida, genera las APK firmadas y despliega la web y las APK en Cloudflare
# (sitio principal) y en Vercel (se mantiene para las APK antiguas, que buscan ahí sus actualizaciones)
# (apk/ultima.json: la app instalada lo consulta al abrirse y ofrece actualizarse).
#   bash tool/publicar.sh            # todo
#   bash tool/publicar.sh web        # solo la web (vuelve a subir las últimas APK publicadas)
#   bash tool/publicar.sh apk        # solo las APK (reutiliza la última web compilada)
# Antes de publicar una APK nueva, sube el número después del «+» en pubspec.yaml (version: 1.3.0+6).
# Requisitos (una vez): `npx wrangler login`, `vercel login`, vercel/.vercel/project.json (enlace al proyecto, fuera de git)
# y android/key.properties + android/pendientes-firma.jks para firmar la APK (fuera de git).
# La web y la APK NO llevan el token: hablan con el intermediario (vercel/nucleo.mjs), que corre en
# cloudflare/worker.js y en vercel/api/panel.js.
# ¿Por qué Cloudflare? Desde algunos proveedores de internet ciertas IPs de *.vercel.app no responden
# (ERR_CONNECTION_TIMED_OUT intermitente).
set -euo pipefail
cd "$(dirname "$0")/.."

# Git Bash (Windows) convierte por su cuenta los argumentos que parecen rutas: "/api/panel" acabaría como
# "C:/Program Files/Git/api/panel" dentro de la app. Esto lo desactiva.
export MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL='*'

SITIO="${SITIO:-https://panel-pendientes.pages.dev}"
QUE="${1:-todo}"

echo "▶ Validando (análisis, pruebas de la app y del intermediario)…"
if flutter analyze 2>&1 | grep -E "^\s*error " ; then echo "✖ flutter analyze tiene errores"; exit 1; fi
flutter test >/dev/null || { echo "✖ fallan las pruebas de Flutter"; exit 1; }
node --test vercel/panel.test.mjs app-script/api.test.mjs >/dev/null 2>&1 || { echo "✖ fallan las pruebas del intermediario o del Apps Script"; exit 1; }

# Comprueba que un directorio o archivo no contenga los valores del .env.
sin_secretos() {
  python -I - "$1" <<'EOF'
import os, re, sys, zipfile
env = {}
if os.path.exists('.env'):
    for l in open('.env', encoding='utf-8'):
        l = l.strip()
        if '=' in l and not l.startswith('#'):
            k, v = l.split('=', 1)
            env[k] = v.strip()
valores = [v.encode() for k, v in env.items() if k in ('PANEL_TOKEN', 'CLAVE_EQUIPO', 'PANEL_URL') and v]
def contenidos(ruta):
    if ruta.endswith('.apk'):
        with zipfile.ZipFile(ruta) as z:
            for n in z.namelist():
                yield n, z.read(n)
    else:
        for raiz, _, archivos in os.walk(ruta):
            for a in archivos:
                p = os.path.join(raiz, a)
                if a.startswith('.env'):
                    yield p, b'.env'
                    continue
                yield p, open(p, 'rb').read()
malos = [n for n, c in contenidos(sys.argv[1])
         if c == b'.env' or any(v in c for v in valores) or re.search(rb'AKfyc[A-Za-z0-9_-]{20,}', c)]
if malos:
    print('✖ información sensible en', sys.argv[1], '→', malos[:5])
    sys.exit(1)
print('✔ sin secretos en', sys.argv[1])
EOF
}

VERSION=$(grep -E '^version:' pubspec.yaml | awk '{print $2}' | tr -d '\r')
NOMBRE="${VERSION%%+*}"
BUILD="${VERSION##*+}"
# Últimas APK publicadas y su apk/ultima.json. Se guardan aquí para incluirlas en cada despliegue:
# un despliegue de Vercel reemplaza todo el sitio, y sin ellas la app ya no encontraría la actualización.
OTA=build/ota

# ---- APK (una por arquitectura: cada teléfono descarga solo la suya) ----
if [ "$QUE" = "todo" ] || [ "$QUE" = "apk" ]; then
  if [ ! -f android/key.properties ]; then
    echo "✖ Falta android/key.properties: una APK firmada con la llave de depuración no puede actualizar la instalada."
    exit 1
  fi
  echo "▶ Generando las APK $VERSION (arm64-v8a y armeabi-v7a)…"
  flutter build apk --release --split-per-abi --target-platform android-arm,android-arm64 \
    --dart-define=PANEL_PROXY="$SITIO/api/panel" >/dev/null
  SALIDA=build/app/outputs/flutter-apk
  # grep -c lee todo (con -q cortaría la tubería y pipefail lo daría por fallo).
  if [ "$(unzip -p "$SALIDA/app-arm64-v8a-release.apk" lib/arm64-v8a/libapp.so | grep -ac "$SITIO/api/panel")" = "0" ]; then
    echo "✖ La APK no apunta a $SITIO/api/panel."; exit 1
  fi
  rm -rf "$OTA" && mkdir -p "$OTA/apk"
  for ABI in arm64-v8a armeabi-v7a; do
    sin_secretos "$SALIDA/app-$ABI-release.apk"
    cp "$SALIDA/app-$ABI-release.apk" "$OTA/apk/Pendientes-$NOMBRE-$ABI.apk"
  done
  python -I - "$OTA/apk" "$NOMBRE" "$BUILD" <<'EOF'
import json, os, sys
carpeta, nombre, build = sys.argv[1], sys.argv[2], int(sys.argv[3])
apks = {}
for abi in ('arm64-v8a', 'armeabi-v7a'):
    archivo = f'Pendientes-{nombre}-{abi}.apk'
    apks[abi] = {'archivo': f'apk/{archivo}', 'tamano': os.path.getsize(os.path.join(carpeta, archivo))}
with open(os.path.join(carpeta, 'ultima.json'), 'w', encoding='utf-8') as f:
    json.dump({'version': nombre, 'build': build, 'apks': apks}, f, indent=2)
EOF
  # Copia para instalar a mano (casi todos los teléfonos actuales son arm64).
  cp "$OTA/apk/Pendientes-$NOMBRE-arm64-v8a.apk" "build/Pendientes-$VERSION.apk"
  echo "✔ APK: build/Pendientes-$VERSION.apk ($(du -h "build/Pendientes-$VERSION.apk" | cut -f1)) y armeabi-v7a en $OTA/apk"
fi

# ---- Web + APK en Vercel ----
if [ "$QUE" = "todo" ] || [ "$QUE" = "web" ] || [ ! -f build/web/main.dart.js ]; then
  echo "▶ Compilando la web…"
  flutter build web --release --dart-define=PANEL_PROXY=/api/panel >/dev/null
fi
# La app debe llamar a /api/panel (relativo a la página), no a una ruta del disco.
if ! grep -q '"/api/panel"' build/web/main.dart.js || grep -q 'Program Files' build/web/main.dart.js; then
  echo "✖ La dirección del intermediario quedó mal dentro de la web (debe ser /api/panel)."; exit 1
fi
rm -rf build/vercel && mkdir -p build/vercel/api
cp -r build/web/. build/vercel/
cp vercel/api/panel.js build/vercel/api/
cp vercel/nucleo.mjs build/vercel/
cp vercel/vercel.json vercel/package.json vercel/.vercelignore build/vercel/
cp -r vercel/.vercel build/vercel/
if [ -f "$OTA/apk/ultima.json" ]; then
  cp -r "$OTA/apk" build/vercel/
else
  echo "⚠ No hay APK publicada en $OTA: la app no verá actualizaciones hasta que ejecutes «bash tool/publicar.sh» (todo)."
fi
sin_secretos build/vercel
MB=$(du -sm build/vercel | cut -f1)
if [ "$MB" -gt 95 ]; then
  echo "✖ El despliegue pesa $MB MB y el plan gratuito de Vercel admite unos 100 MB por subida."; exit 1
fi
# Cloudflare: los mismos archivos (sin los de Vercel) más _headers; cloudflare/wrangler.jsonc los toma de aquí.
rm -rf build/cloudflare && mkdir -p build/cloudflare
cp -r build/web/. build/cloudflare/
[ -d build/vercel/apk ] && cp -r build/vercel/apk build/cloudflare/
cp cloudflare/_headers build/cloudflare/
sin_secretos build/cloudflare
echo "▶ Desplegando en Cloudflare…"
# Worker en workers.dev: lo usan las APK 1.5.3 (búsqueda de actualizaciones e intermediario).
(cd cloudflare && npx -y wrangler@4 deploy >/dev/null)
# Pages (sitio principal): el mismo worker.js como _worker.js (carpeta: sus archivos no se sirven).
rm -rf build/pages && cp -r build/cloudflare build/pages && mkdir -p build/pages/_worker.js
sed "s#'../vercel/nucleo.mjs'#'./nucleo.mjs'#" cloudflare/worker.js > build/pages/_worker.js/index.js
cp vercel/nucleo.mjs build/pages/_worker.js/
(cd build/pages && npx -y wrangler@4 pages deploy . --project-name panel-pendientes --branch main   --commit-dirty=true >/dev/null)
echo "▶ Desplegando en Vercel ($MB MB)…"
(cd build/vercel && vercel deploy --prod --yes >/dev/null)
rm -f build/vercel/.env*
echo "✔ Publicado en $SITIO$([ -f "$OTA/apk/ultima.json" ] && echo " (la app avisará de la versión $(python -I -c "import json,sys;print(json.load(open(sys.argv[1]))['version'])" "$OTA/apk/ultima.json"))")"
