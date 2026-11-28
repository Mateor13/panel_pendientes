# Panel de Pendientes (Flutter)

App móvil para ver y editar los pendientes del personal (Mateo, Joss y quien se agregue): calendario mensual/semanal, lista con búsqueda,
tablero por estado (arrastrar y soltar), checklist y comentarios. Usa como backend el **Panel de Pendientes**
publicado en Google Apps Script (`doPost` con token).

## Puesta en marcha

```bash
flutter create . --project-name panel_pendientes --org com.novoeventos   # genera android/ ios/ (una vez)
flutter pub get
flutter test
flutter run
```

Al abrir la app, entra a **Ajustes** y escribe:
- la URL `/exec` del panel (Implementar → Aplicación web),
- el token (`crearTokenApi()` en Apps Script),
- quién eres (Mateo o Joss). Se guardan en el almacén seguro del dispositivo.

Android: `flutter_secure_storage` necesita `minSdkVersion 23` en `android/app/build.gradle`.

## Personal dinámico

La lista de personas la manda el panel. Desde **Ajustes → Personal** se agrega a alguien (se crea su pestaña en la
hoja de cálculo y aparece con su color en filtros, calendario y formulario) o se le quita. Mateo y Joss no se pueden
quitar. Reglas: dos o más personas del personal en un pendiente = «Compartidas»; una sola = es suya; ninguna = según la pestaña.
Requiere la versión del `Code.gs` con `agregarPersona`/`quitarPersona`.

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

Requiere el `Code.gs` nuevo (la API manda `ultimoCambio` y `bloqueo`). El script `tool/configurar_android.dart` agrega lo que `url_launcher` necesita en `AndroidManifest.xml`.

No incluido: notificaciones push en el teléfono, foto desde la cámara y widget de pantalla de inicio (necesitan
configuración nativa de Android/iOS). Los recordatorios por correo los manda el panel (Ajustes del panel web).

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
