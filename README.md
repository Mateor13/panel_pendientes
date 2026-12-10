# Panel de Pendientes (Flutter)

App móvil para ver y editar los pendientes del personal (Mateo, Joss y quien se agregue): calendario mensual/semanal, lista con búsqueda,
tablero por estado (arrastrar y soltar), checklist y comentarios. Usa como backend el **Panel de Pendientes**
publicado en Google Apps Script: [app-script/code.gs](app-script/code.gs) es solo una API (`doPost` con token), sin
interfaz propia. Para actualizarla se pega en *Extensiones → Apps Script* de la hoja y se implementa una nueva versión
(*Implementar → Gestionar implementaciones → editar → Nueva versión*), así la URL `/exec` no cambia.

### Dónde se guardan los datos

En la hoja de cálculo, tres pestañas planas (como un CSV: solo texto, sin formato, listas desplegables ni fórmulas):

| Pestaña | Una fila por | Columnas |
|---|---|---|
| `PENDIENTES` | pendiente | id, tarea, estado, prioridad, responsables, locales, fecha (`yyyy-mm-dd`), hora, horaFin, inicio, repite, notas, etiquetas, checklist (JSON), bloqueo (JSON), creado, actualizado |
| `COMENTARIOS` | comentario | id, tareaId, autor, fecha, texto |
| `HISTORIAL` | cambio anotado | tareaId, usuario, fecha, texto |

Cada pendiente tiene un `id` que no cambia al renombrarlo; comentarios e historial van por ese `id`. Las reglas
(opciones válidas, nombres únicos, horas) las aplica el Apps Script. No hay pestañas por persona: un pendiente es de
quienes figuran como responsables. Pruebas sin Google: `node --test app-script/api.test.mjs` (hoja simulada en memoria).

## Puesta en marcha

La URL `/exec` del panel y el token de la API no se escriben en la app: van en un archivo `.env`
(no se sube a git) y se incorporan al compilar.

```bash
cp .env.example .env        # y rellena PANEL_URL y PANEL_TOKEN
flutter pub get
flutter test
flutter run --dart-define-from-file=.env              # o -d chrome para la web
flutter build apk --dart-define-from-file=.env        # al compilar para publicar
```

- `PANEL_URL`: Apps Script → Implementar → Administrar implementaciones → URL de la Aplicación web (termina en `/exec`).
- `PANEL_TOKEN`: en Apps Script, ejecuta `crearTokenApi()` y cópialo del registro de ejecución.
- En VS Code, las configuraciones de `.vscode/launch.json` ya pasan el `.env`.

Al abrir la app aparece **¿Quién eres?** con el personal registrado en el panel: se toca el nombre y se entra
(no hay contraseña). Se recuerda en el dispositivo; para cambiar, toca tu nombre en el menú lateral o usa
**Ajustes → Cambiar**.

> El `.env` mantiene la URL y el token fuera del código y del repositorio, pero quedan dentro de la app compilada
> (en la web, dentro del JavaScript que descarga el navegador). Quien tenga la app podría extraerlos: compártela
> solo con el equipo y, si el token se filtra, genera otro con `crearTokenApi()`.

## Publicación: web en Vercel y APK

- **Web:** https://panel-pendientes.mateo-torres-449.workers.dev (Cloudflare, `cloudflare/`). Se publica también en https://panel-pendientes-rust.vercel.app para las APK antiguas: desde algunos proveedores ciertas IPs de `*.vercel.app` no responden.
- **Intermediario** (`vercel/api/panel.js`): la web y la APK no llevan la URL `/exec` ni el token. Hablan con
  `/api/panel`, que comprueba la **clave de equipo** y reenvía al panel con el token. URL, token y clave viven en las
  variables de entorno de Vercel (`PANEL_URL`, `PANEL_TOKEN`, `CLAVE_EQUIPO`, marcadas como sensibles).
- La app pide la clave de equipo una vez por dispositivo (la misma para todos; no es un login). Está en tu `.env`.
  Para cambiarla: edítala en `.env` y en Vercel (`vercel env add CLAVE_EQUIPO production --sensitive --force`);
  en la app, **Ajustes → Cambiar clave**.

```bash
bash tool/publicar.sh        # valida, genera las APK y despliega la web y las APK en Vercel
bash tool/publicar.sh web    # solo la web (vuelve a subir las últimas APK publicadas)
bash tool/publicar.sh apk    # solo las APK (reutiliza la última web compilada)
```

El script se detiene si fallan el análisis o las pruebas, o si encuentra el token, la clave o la URL del panel
dentro de lo que va a publicar.

**Solo se publica con el script.** Vercel no puede compilar la app de Flutter desde el repositorio: un despliegue
automático desde GitHub sube un sitio vacío (todo da 404). Por eso el `vercel.json` de la raíz desactiva los
despliegues desde Git (`git.deploymentEnabled: false`); el que usa el sitio es `vercel/vercel.json`.

**Firma de la APK:** `android/key.properties` y `android/pendientes-firma.jks` (fuera de git). Guarda una copia de
los dos en un lugar seguro: sin ellos, una APK nueva no se instala encima de la anterior (habría que desinstalar).
Antes de cada versión nueva sube `version:` en `pubspec.yaml` (p. ej. `1.3.0+6` → `1.3.1+7`): la app compara
el número después del «+», así que si no cambia nadie verá la actualización. Sin `key.properties` el script no publica APK.

### Actualizaciones de la APK desde Vercel

- El script compila una APK por arquitectura (`--split-per-abi`: arm64-v8a ≈ 21 MB y armeabi-v7a ≈ 19 MB) y las sube a
  `/apk/` junto con `/apk/ultima.json` (versión, número de compilación y archivo de cada arquitectura).
- La app (Android) consulta `ultima.json` al abrirse y al volver al frente (como mucho cada 30 min). Si hay una versión
  más nueva, muestra un aviso arriba; **Actualizar** descarga la APK de su arquitectura y abre el instalador de Android.
- Android no deja instalar en silencio fuera de la Play Store: el usuario confirma cada instalación, y la primera vez
  activa «Permitir de esta fuente» para Pendientes (la app abre ese ajuste y sigue sola al volver).
- Con APK divididas, Flutter suma 1000 × arquitectura al `versionCode` (arm64 = 2000 + build). Por eso, después de
  publicar APK divididas, **no vuelvas a publicar una APK universal**: tendría un `versionCode` menor y no se instalaría encima.
- Las últimas APK publicadas se guardan en `build/ota/` (fuera de git) porque cada despliegue reemplaza todo el sitio.
  En otra computadora, ejecuta primero `bash tool/publicar.sh` (todo) antes de usar `web`.
- Lo nativo está en `MainActivity.kt` (canal `panel_pendientes/actualizar`) y en el `FileProvider` del manifiesto
  (`tool/configurar_android.dart` lo agrega). El plan gratuito de Vercel admite unos 100 MB por subida: el script
  se detiene si el sitio pasa de 95 MB.

### Protección contra subir información sensible

El repositorio es público. `.gitignore` excluye `.env`, llaves y credenciales, y el hook `.githooks/pre-commit`
detiene el commit si se prepara un archivo sensible o un texto que parece secreto (token, URL `/exec`, ID de hoja, llaves).
Actívalo una vez en cada clon:

```bash
git config core.hooksPath .githooks
```

Android: `flutter_secure_storage` necesita `minSdkVersion 23` en `android/app/build.gradle`.

## Personal dinámico

La lista de personas la manda el panel. Desde **Ajustes → Personal** se agrega a alguien (aparece con su color en filtros,
calendario y formulario) o se le quita. Mateo y Joss no se pueden
quitar. Reglas: dos o más personas del personal en un pendiente = «Compartidas»; una sola = es suya; ninguna = «Compartidas».

## Filtros

La agenda (Calendario) y «Todos los pendientes» (Lista) muestran la misma barra de filtros: buscar, persona, estado,
prioridad, local, fecha (con rango) y etiqueta. Los dos leen el mismo `FiltroPendientes` del `PanelNotifier`, así que
un cambio en una pantalla se ve en la otra. El tablero también los usa, salvo el de estado (cada columna ya es un estado).

## Orden y seguimiento

- **Hoy** (primera pestaña): vencidos, para hoy, prioridad alta sin fecha, sin movimiento hace 7+ días y bloqueados cuya
  dependencia ya terminó; cifras de la semana y carga por persona (verde hasta 5 abiertos, ámbar hasta 10, rojo más de 10).
- **Lista:** agrupar por estado, persona, local, prioridad, etiqueta o fecha. Mantén pulsada una fila para seleccionar varias
  y cambiar estado, prioridad, fecha o responsable de una vez.
- **Tablero:** columnas por estado o por persona.
- **Plantillas** (en el formulario, hasta 6, se guardan en el dispositivo) y **duplicar** desde el detalle.
- **Franja de color** por prioridad, **modo compacto** (botón de la barra superior), enlaces tocables y @menciones en notas y comentarios.
- **Sin conexión:** se muestra la última copia del panel; para cambiar algo hace falta conexión.

El script `tool/configurar_android.dart` agrega lo que `url_launcher` necesita en `AndroidManifest.xml`.

No incluido: foto desde la cámara y widget de pantalla de inicio (necesitan configuración nativa de Android/iOS).

## Recordatorios (Android)

**Ajustes → Recordatorios** activa una notificación en el teléfono antes de cada pendiente abierto con fecha que
te tenga como responsable: 1 hora, 24 horas o 48 horas antes, o una antelación personalizada (minutos, horas o
días, hasta 30 días). Si el pendiente no tiene hora, se toma como a las 9:00. El ajuste es de cada dispositivo.

- Los avisos se programan en el propio teléfono (`flutter_local_notifications`): llegan aunque la app esté cerrada,
  pero se calculan con los datos que la app vio la última vez. Al abrirla o actualizar el panel se rehacen.
  Se programan como mucho los 60 más próximos.
- Al activarlos, Android pide permiso para notificaciones. Si se niega, se habilita en *Ajustes de Android → Apps →
  Pendientes → Notificaciones*.
- En la web no hay recordatorios (el navegador no avisa con la pestaña cerrada).
- Los permisos (`POST_NOTIFICATIONS`, `USE_EXACT_ALARM`, `RECEIVE_BOOT_COMPLETED`) y los receptores del plugin los
  agrega `tool/configurar_android.dart`; el plugin necesita *desugaring* en `android/app/build.gradle.kts`.

## Ajustes compartidos

- **Opciones de los pendientes:** estados, prioridades y locales nuevos para todo el equipo (los de la hoja son fijos).
- **Resumen semanal por correo:** el día y la hora que se elijan, cada persona recibe lo completado en los últimos 7 días,
  lo atrasado y lo que vence en los próximos 7. Lo envía el Apps Script con un disparador semanal.

## Calendario: mover entre días

Arrastra un pendiente a otro día para cambiar su fecha (se conserva la hora). En escritorio se arrastran los
eventos del mes o los de la agenda; en el teléfono, mantén pulsado un pendiente de la agenda y suéltalo en el día.
El aviso que aparece permite **Deshacer** o **Aceptar** (lo cierra).

## Agendar por voz

El botón del micrófono (sobre «Nuevo» en el teléfono, junto a «Nuevo pendiente» en escritorio y en la agenda del
calendario) escucha una frase y la interpreta, por ejemplo:

- «Llamar al DJ mañana a las 5 de la tarde para Joss»
- «Recuérdame pagar las flores el viernes a las 10, es urgente»
- «Reunión con proveedores el 3 de diciembre a las 9 y media de la mañana»

Lo que entiende ([interpretar_dictado.dart](lib/domain/usecases/interpretar_dictado.dart)):

- **Fecha:** hoy, esta tarde, mañana, pasado mañana, días de la semana («el lunes 7», «el martes de la próxima
  semana»), «el 15», «el primero de diciembre», «25/12», «en 3 días», «la otra semana», «el fin de semana»,
  «a fin de mes», «el 5 del mes que viene».
- **Hora:** «a las 5 y media», «a las 3 y 20», «5:00 p. m.», «8 de la noche», «12 de la noche» (medianoche),
  «de 3 a 5 de la tarde» (se toma el inicio), «al mediodía», «a primera hora», «en media hora», «en 2 horas».
- **Personas:** «para», «con», «asignado a», «a cargo de» + alguien del personal, también «para mí». Los nombres
  se reconocen aunque el dictado los escriba distinto («Jos», «Yos» → Joss).
- **Local:** «en Aqua», «en el local IDV» (también «en agua» o «i d v», como suele escribirlo el dictado).
- **Prioridad:** «urgente», «cuanto antes» → alta; «prioridad media»; «no es urgente», «sin prisa» → baja.
- Quita órdenes y muletillas («oye, recuérdame que tengo que…», «por favor»).

Después abre el formulario ya relleno para revisarlo. Sin fecha, una hora se entiende para hoy (o mañana si ya pasó);
de 1 a 7 sin «de la mañana» se entiende por la tarde. El reconocimiento usa el español del teléfono (p. ej. de
Ecuador) y, si falla, dice por qué (no se escuchó, sin conexión, sin permiso del micrófono).

- **Web:** funciona en Chrome y Edge (Firefox no tiene reconocimiento de voz: se puede escribir la frase).
- **Android:** `dart run tool/configurar_android.dart` agrega el permiso de micrófono (y el de internet).
- **iOS:** agrega `NSMicrophoneUsageDescription` y `NSSpeechRecognitionUsageDescription` en `ios/Runner/Info.plist`.

## Asistente de Google y atajos (Android)

La app entiende enlaces `panelpendientes://nuevo?tarea=…&fecha=2026-12-02` y `panelpendientes://abrir?seccion=hoy|calendario|lista|tablero`.
Con ellos funcionan los atajos del ícono, el Asistente y cualquier otra app o rutina que abra un enlace.

```
flutter create .
flutter pub get
dart run tool/configurar_android.dart   # crea los atajos y el enlace en AndroidManifest.xml (se puede repetir)
```

- **Funciona de inmediato:** «Ok Google, abre Pendientes»; mantener pulsado el ícono muestra «Nuevo pendiente» y «Hoy».
- **Probar un enlace sin voz:** `adb shell am start -a android.intent.action.VIEW -d "panelpendientes://nuevo?tarea=Probar"`.
- **Con voz y parámetros** («crea un pendiente …», «abre la lista en Pendientes»): son *App Actions* y Google las activa solo si la app
  está publicada en Google Play (la prueba interna sirve para desarrollar, pero hay que pedir la revisión). Se prueban con el plugin
  *Google Assistant* de Android Studio, con la misma cuenta de Google en el teléfono, en Android Studio y en Play Console.
- Si `MainActivity` no está en el paquete igual al `applicationId`, ajusta `targetClass` en `android/app/src/main/res/xml/shortcuts.xml`.
- iOS (Siri) no está incluido: necesita código nativo propio.

## Arquitectura (clean architecture)

```
lib/
  core/          errores, cliente HTTP, utilidades de fecha
  domain/        entidades, contratos de repositorio y casos de uso (Dart puro, sin Flutter)
  data/          datasource remoto, mapper JSON → entidades, implementaciones de repositorio
  presentation/  notifiers (estado), páginas y widgets
  main.dart      raíz de composición: único lugar que elige implementaciones concretas
```

Dependencias: `presentation → domain ← data`. El dominio no conoce HTTP, JSON ni Flutter.

### SOLID
- **S**: cada caso de uso hace una cosa (`CambiarEstado`, `AlternarPaso`…); el mapper solo traduce JSON; el cliente solo habla HTTP.
- **O**: nuevas acciones del panel = nuevo caso de uso o método del datasource, sin tocar lo existente.
- **L**: `PanelRepositoryImpl` y los falsos de las pruebas son intercambiables por sus contratos.
- **I**: lectura (`PanelRepository`), escritura (`PendientesEscritura`) y ajustes (`AjustesRepository`) son contratos separados.
- **D**: casos de uso y notifiers dependen de abstracciones; `main.dart` inyecta las implementaciones.

## Pruebas
`flutter test` cubre entidades (grupos, vencidas), mapper JSON, repositorio (formato enviado al panel) y casos de uso.
