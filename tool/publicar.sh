#!/usr/bin/env bash
# Publica la app: valida, despliega la web en Vercel y genera la APK firmada.
#   bash tool/publicar.sh            # todo
#   bash tool/publicar.sh web        # solo Vercel
#   bash tool/publicar.sh apk        # solo la APK
# Requisitos (una vez): `vercel login`, vercel/.vercel/project.json (enlace al proyecto, fuera de git)
# y android/key.properties + android/pendientes-firma.jks para firmar la APK (fuera de git).
# La web y la APK NO llevan el token: hablan con el intermediario de Vercel (vercel/api/panel.js).
set -euo pipefail
cd "$(dirname "$0")/.."

SITIO="${SITIO:-https://panel-pendientes-rust.vercel.app}"
QUE="${1:-todo}"

echo "▶ Validando (análisis, pruebas de la app y del intermediario)…"
if flutter analyze 2>&1 | grep -E "^\s*error " ; then echo "✖ flutter analyze tiene errores"; exit 1; fi
flutter test >/dev/null || { echo "✖ fallan las pruebas de Flutter"; exit 1; }
node --test vercel/panel.test.mjs >/dev/null 2>&1 || { echo "✖ fallan las pruebas del intermediario"; exit 1; }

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

if [ "$QUE" = "todo" ] || [ "$QUE" = "web" ]; then
  echo "▶ Compilando la web…"
  flutter build web --release --dart-define=PANEL_PROXY=/api/panel >/dev/null
  rm -rf build/vercel && mkdir -p build/vercel/api
  cp -r build/web/. build/vercel/
  cp vercel/api/panel.js build/vercel/api/
  cp vercel/vercel.json vercel/package.json vercel/.vercelignore build/vercel/
  cp -r vercel/.vercel build/vercel/
  sin_secretos build/vercel
  echo "▶ Desplegando en Vercel…"
  (cd build/vercel && vercel deploy --prod --yes >/dev/null)
  rm -f build/vercel/.env*
  echo "✔ Web publicada en $SITIO"
fi

if [ "$QUE" = "todo" ] || [ "$QUE" = "apk" ]; then
  [ -f android/key.properties ] || echo "⚠ Sin android/key.properties: la APK se firmará con la llave de depuración."
  echo "▶ Generando la APK…"
  flutter build apk --release --dart-define=PANEL_PROXY="$SITIO/api/panel" >/dev/null
  APK=build/app/outputs/flutter-apk/app-release.apk
  sin_secretos "$APK"
  VERSION=$(grep -E '^version:' pubspec.yaml | awk '{print $2}')
  cp "$APK" "build/Pendientes-$VERSION.apk"
  echo "✔ APK: build/Pendientes-$VERSION.apk"
fi
