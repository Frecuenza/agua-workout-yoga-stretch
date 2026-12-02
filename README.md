# Workout App

Aplicación Flutter (prototipo) para gestionar **rutinas de ejercicio** y agruparlas en **workouts**. Sirve para cualquier disciplina: yoga, entrenamiento de fuerza, cardio, etc. Funciona en **Android** y en **Web** (Chrome).

## Características

- **Rutinas** (CRUD completo): nombre, duración (**siempre en segundos**), repeticiones, URL de foto y descripción en **Markdown**.
  - Al guardar, es obligatorio ingresar **duración o repeticiones**, pero **nunca ambas** en la misma rutina. Al escribir una se limpia la otra automáticamente.
  - **Instrucciones numeradas**: se pueden agregar pasos con texto y **duración en segundos O repeticiones** (nunca ambas en el mismo paso). Se pueden subir, bajar y eliminar. Si la rutina tiene instrucciones, sus duraciones/repeticiones se **suman** y reemplazan a las del formulario.
  - La descripción se muestra formateada por defecto; al tocar "Editar" se ve el código Markdown y el botón ojo 👁️ permite previsualizar.
- **Workouts** (CRUD completo): nombre, descripción Markdown y selección múltiple de rutinas.
  - Una rutina puede pertenecer a **varios workouts**.
  - Se pueden agregar rutinas a workouts desde la lista (botón ➕) o desde el formulario de la rutina.
  - En el formulario del workout ya no se listan todas las rutinas: el botón **Agregar** abre una **pantalla completa** con **buscador en vivo**, el interruptor **Solo sin asignar** (activo por defecto) y paginación de **10 en 10** con "Cargar más". Al desactivar el interruptor se muestran todas las rutinas, excepto las ya agregadas al workout actual. Se pueden marcar varias y confirmar de una vez.
  - **Selección múltiple**: desde el icono ☑️ del AppBar se activa el modo selección; marcá varias rutinas y con **"Eliminar rutinas"** las borrás masivamente (solo rutinas; también se quitan de todos los workouts) tras confirmar. Para agregar rutinas a workouts, usá el botón ➕ de cada rutina o el formulario del workout.
  - **Orden de ejecución**: al crear/editar un workout, las rutinas seleccionadas aparecen en la sección "Orden de ejecución" y se pueden reordenar arrastrando ⋮≡. El reproductor las recorre en ese orden. Tocá una rutina para abrir directamente su editor.
  - **Eliminar**: no hay botón de papelera. Deslizá la fila hacia la **izquierda** (en Workouts y en Rutinas) y confirmá en el diálogo antes de borrar. Al eliminar una rutina, también se quita de todos los workouts.
  - **Duración total estimada**: cada fila del listado de Workouts muestra la cantidad de rutinas abreviada y los **minutos** (por ejemplo, `11 rut · 18 min`). Suma el tiempo de todas las rutinas (instrucciones incluidas), el descanso del workout o el global, y la preparación inicial. Usa el **intervalo de repeticiones** configurado. Se descartan los segundos; no incluye pausas manuales ni la espera por la lectura en voz alta.
- **Orden personalizado**: las rutinas y los workouts se pueden reordenar arrastrando el ícono ⋮≡ (a la izquierda de cada fila), igual que los pasos dentro del "Orden de ejecución" de un workout. El orden se guarda localmente y, en el caso de las rutinas, se respeta incluso con búsqueda/filtro activo.
- **Búsqueda y filtros** en la lista de rutinas:
  - Buscador en vivo (sin presionar Enter) por nombre de rutina o de workout.
  - Filtro múltiple por workouts (ícono de embudo en la misma fila del buscador).
- **Stats**: nuevo destino del menú, después de **Rutinas** (`Workouts · Rutinas · Stats · Config.`). Cada workout completado se guarda localmente y se muestran **workouts**, **minutos**, **racha**, **últimos 7 días**, un mini gráfico de constancia y el historial de workouts realizados.
- **Reproductor de workouts**: botón ▶ en cada workout que abre una pantalla a pantalla completa con la imagen grande, el nombre y la descripción Markdown de cada rutina, en el orden guardado. Incluye **Siguiente/Anterior**, **avance automático** y pantalla final de "Workout completado".
  - Una rutina sin instrucciones se ejecuta según su único valor: si es de **duración**, hace cuenta regresiva; si es de **repeticiones**, avanza una repetición por intervalo.
  - Con **instrucciones**, se muestra solo el **título y el paso actual** (sin descripción). Los pasos avanzan uno por uno. Las instrucciones **no** aparecen en preparación ni en descansos.
  - En los pasos o rutinas de **tiempo**, al quedar **N segundos** (configurable, 3 por defecto) aparece un contador grande y **suena un tono sutil en cada segundo** (3, 2 y 1 con el valor por defecto). En **0** suena el **aviso claro** (el tono que antes marcaba 3 y 2), más fuerte y distinto del conteo. Al terminar **todo el workout** suena un **gong/cuenco tibetano agudo y metálico, más fuerte y prolongado** (tres golpes decrecientes como campanada y cola larga) que marca la meta, distinto de los pitidos de cada paso o repetición.
  - En los pasos o rutinas por **repeticiones**, el conteo baja desde **M segundos** (configurable, 3 por defecto) y **suena al terminar en 0**, sumando una repetición; luego vuelve a M y repite. Así, la **primera** repetición también suena (al llegar a 0, no al inicio) y el "Intervalo de repeticiones" funciona igual con 3, 5 o cualquier valor. La última repetición usa directamente el **pitido final**, sin solapar dos sonidos. El aviso de "**Segundos de conteo**" **no se usa acá**: solo aplica a duración, preparación y descansos.
  - **Modo imagen**: deslizá hacia **abajo** desde la **rayita** superior del panel (la manija gris centrada) para ocultarlo todo y dejar solo la foto a pantalla completa. Deslizar desde la imagen **ya no oculta** el panel, para evitar que se esconda sin querer; el gesto necesita un recorrido mínimo de 48 px. Para volver, deslizá hacia **arriba** sobre la imagen, tocala o tocá la flecha ↑ que aparece abajo. El cronómetro sigue visible.
- **Descanso entre rutinas**: se configura globalmente en "Config." (por defecto 30 segundos). La **primera vez** que se da ▶ aparece un diálogo para ajustarlo; las siguientes veces el workout arranca directo con el valor guardado. Durante la reproducción se puede cambiar con **Modificar**. El valor elegido se guarda **por workout**. Al arrancar se muestra primero una pantalla de **Preparación** con la imagen, el nombre y la descripción del primer ejercicio. Entre rutinas se muestra la misma pantalla de descanso con la **imagen, el nombre y la descripción Markdown de la siguiente rutina**, cuenta regresiva y opción de saltarlo. Tanto la **Preparación** como los **Descansos** se pueden **pausar** con **Pausar / Reanudar**: el conteo se congela y sigue desde el tiempo restante.
- **Salir y continuar después**: en cualquier momento se puede salir con el ícono ✕ (o el botón atrás del dispositivo); se pide confirmación y, si el workout ya había avanzado, se guarda el progreso (paso, repeticiones, tiempo restante y si estaba pausado). Al volver a abrir ese workout aparece la opción de **"Reiniciar el workout"** o **"Continuar donde se quedó anteriormente"**. El progreso se descarta al completar o al reiniciar, y también se guarda si la app pasa a segundo plano.
- **Importación masiva por CSV**: desde "Config." → "Importar rutinas (CSV)". Importa **solo rutinas** y las vincula a workouts por nombre (si el workout no existe, se crea). Detecta duplicados por nombre y permite **omitir** o **actualizar** las rutinas existentes. Ver [formato](#importación-csv).
- **Lectura en voz alta**: durante la preparación y los descansos se lee el **título** del ejercicio. El idioma se **detecta automáticamente del dispositivo** (por ejemplo `es-AR` o `es-ES`) y se usa una voz disponible de ese idioma del motor del sistema (normalmente Google TTS), en lugar de quedar en inglés. En "Config." → "Lectura en voz alta" se elige qué se lee: **ninguno**, **solo título**, **solo descripción** o **título y descripción** (los marcadores Markdown se ignoran). Si activás **"Leer instrucciones"** en Config., al iniciar cada paso se lee su **texto**; En "Config." → "Detalle de las instrucciones" podés elegir que también diga la **cantidad de repeticiones** (por ejemplo: "Inhala, 10 repeticiones") y/o la **duración en segundos** de los pasos por tiempo (por ejemplo: "Inhala, 30 segundos"), o dejar ambos apagados para oír solo el texto. Por defecto se leen las repeticiones y **no** los segundos. Al **primer paso de cada rutina con instrucciones** se le antepone **"Inicio"** («Inicio. Inhala»); el resto de los pasos de esa misma rutina se leen sin esa palabra y se vuelve a decir al pasar a otra rutina. El **conteo recién arranca cuando termina la lectura** (se muestra "Escuchando…"). Es un ajuste independiente y usa el mismo idioma del dispositivo; sin él, durante el ejercicio no se lee nada. En "Config." → "Velocidad de la voz" se regula la velocidad (0.5× a 1.5×, **0.9× por defecto** para compensar que la voz del sistema suele sonar rápida; 1.0× es la velocidad normal). El cambio se aplica de inmediato a todas las lecturas y se guarda entre sesiones.
- **Ajustes de ejecución** en "Config." (mínimo 1 segundo, 3 por defecto ambos):
  - **Intervalo de repeticiones**: segundos entre repeticiones; aplica a instrucciones por repeticiones y a rutinas configuradas por repeticiones.
  - **Segundos de conteo**: cuántos segundos antes del final aparece el contador grande y suena un tono **sutil en cada segundo**; aplica a instrucciones de tiempo, rutinas con duración y también a la **Preparación** y a los **Descansos** (en 0 suena el aviso claro). **No aplica a rutinas por repeticiones**, que tienen su propio pitido de repetición.
- **Modo noche**: se activa desde la pestaña "Config." y se guarda la preferencia.
- **Persistencia local** con `shared_preferences` (JSON). No requiere backend.
- Imagen con **frame 1:1** (400×400) centrado en el formulario.

## Importación CSV

El archivo puede tener encabezado (recomendado) o no. Los nombres de columna aceptados son «nombre / rutina», «duración (seg) / duracion / duration», «repeticiones / reps», «foto / imagen / url», «descripción / description», «workout / workouts» e «instrucciones / instruccion / pasos / steps». Si no hay encabezado, se usa este orden:

```csv
nombre,duracion (seg),repeticiones,foto,descripcion,workout,instrucciones
Postura del gato,30,0,https://ejemplo.com/gato.png,"Estira la columna, suave",Yoga matutino,
Sentadillas,0,20,,3 series,Rutina de piernas|Yoga matutino,
Respiración,,,,"Inhala y exhala",Yoga matutino,"Inhala::seg::10|Exhala::seg::20|Repite::rep::5"
```

- La **duración siempre se expresa en segundos**; ya no hay columna `unidad`. Si un CSV antiguo trae esa columna, se ignora y el valor de duración se toma como segundos.
- Varios workouts para una misma rutina: separarlos con `|` o `;` dentro de la celda.
- Los campos que contengan comas o saltos de línea (por ejemplo Markdown) deben ir entre comillas dobles; para una comilla literal, duplicarla (`""`).
- Cada fila debe tener **duración o repeticiones**; si no, se informa el error con el número de fila y se ignora. Si ambas están presentes, se conserva la duración y se descartan las repeticiones.
- El vínculo con workouts por nombre es **insensible a mayúsculas** y se hace siempre, incluso cuando la rutina se omite o se actualiza.
- **Borrar rutinas existentes**: activá ese interruptor para eliminar **todas** las rutinas actuales (y desvincularlas de los workouts) justo antes de importar; los workouts se conservan. Pide confirmación y no borra nada si el CSV no es válido. Es la forma de hacer una importación limpia sin duplicados.
- La importación **espera a que termine la carga local inicial** antes de escribir. Esto evita que en Android (donde `shared_preferences` tarda un poco más) los workouts queden vinculados a rutinas que después desaparecían.
- Al terminar se muestra un resumen: eliminadas, creadas, actualizadas, omitidas, workouts creados, vínculos nuevos y errores.
- **Ejemplo listo para probar:** [`examples/rutinas_yoga_basicas.csv`](examples/rutinas_yoga_basicas.csv) tiene 5 posturas básicas en español, con imágenes de Wikimedia Commons, descripción Markdown, pasos con segundos y repeticiones, y vínculos con los workouts «Yoga básico» y «Rutina matutina».

### Instrucciones en una sola celda

La columna opcional `instrucciones` permite importar los pasos numerados de la rutina. **Todos los pasos van en un mismo campo**, separados por `|`, y cada paso usa la sintaxis:

```text
texto:tipo:cantidad
```

- `tipo` indica si la cantidad es tiempo o repeticiones: `seg` (o `s`, `segundo`, `segundos`, `second`, `seconds`) para **segundos**, y `rep` (o `r`, `repeticion`, `repeticiones`, `reps`, `repetition`, `repetitions`) para **repeticiones**. No se aceptan mayúsculas ni otros valores.
- Cada paso lleva **segundos o repeticiones, nunca ambos**; se pueden mezclar tipos entre pasos. Ejemplo: `Inhala:seg:10|Exhala:seg:20|Repite:rep:5`.
- El texto del paso puede contener dos puntos: solo se interpretan como separadores los dos últimos (`texto: con: signos:seg:10`). Por compatibilidad también se aceptan pasos con `::` (`Inhala::seg::10`).
- Si la celda tiene instrucciones, se **ignoran** `duracion`/`repeticiones` de la fila y la rutina guarda la **suma** de los segundos y de las repeticiones de sus pasos, igual que al crearla desde el formulario. Por eso esa fila no necesita duración ni repeticiones.
- Un paso vacío, sin texto, con cantidad no positiva o con un tipo desconocido produce un error con el **número de fila y de paso**, y la fila se ignora.
- Para CSV sin encabezado, `instrucciones` es la **octava** columna (índice 7); puede omitirse al final.

## Requisitos

| Herramienta | Versión |
| --- | --- |
| Flutter | 3.50.0 (canal `stable`) |
| Dart | SDK `^3.14.0` |
| Java (para Android) | JDK 17 |
| Android SDK | API 36 (compileSdk) |

Verificá tu entorno con:

```bash
flutter --version
flutter doctor -v
```

> **Nota:** se usa el canal `stable`. El canal `master` presentó un crash del compilador Dart durante el desarrollo de este prototipo.

## Instalación

```bash
cd /home/dx/Projects/yoga_app
flutter pub get
```

## Ejecutar la app

### En Android (dispositivo o emulador)

Listá los dispositivos conectados:

```bash
flutter devices
```

Y ejecutá:

```bash
flutter run
```

O para un dispositivo específico:

```bash
flutter run -d <device-id>
```

> Para compilar el APK de release: `flutter build apk --release`

### En Web / Chrome (recomendado para revisión rápida)

```bash
flutter run -d chrome
```

O generá el build estático y servilo:

```bash
flutter build web
python3 -m http.server 8080 --directory build/web
```

Luego abrí **http://localhost:8080** en el navegador.

## Estructura del proyecto

```
lib/
├── main.dart                          # Entry point + MultiProvider (Rutina, Workout, Theme, Config)
├── models/
│   ├── instruccion.dart               # Modelo de paso numerado (tiempo o repeticiones)
│   ├── rutina.dart                    # Modelo Rutina + toJson/fromJson
│   └── workout.dart                   # Modelo Workout + copyWith + toJson/fromJson
├── services/
│   ├── rutina_service.dart            # CRUD de rutinas en SharedPreferences
│   ├── workout_service.dart           # CRUD de workouts + gestión de pertenencias
│   ├── theme_service.dart             # Preferencia de modo noche
│   ├── config_service.dart            # Descanso, intervalo, conteo, lectura y velocidad de voz
│   ├── beep_service.dart              # Pitidos generados en código (WAV)
│   ├── csv_import_service.dart        # Parser CSV + importación y vinculación
│   ├── image_cache_service.dart       # Descarga de fondo y caché de imágenes por URL
│   └── tts_service.dart               # Síntesis de voz del sistema
├── utils/
│   ├── image_url.dart                 # URL del proxy de imágenes (configurable)
│   └── nombres.dart                   # Normalización de nombres para vínculos
├── widgets/
│   └── imagen_remota.dart             # Imagen cacheada con fallback directo ↔ proxy
└── screens/
    ├── home_screen.dart               # Navegación inferior (Workouts / Rutinas / Config.)
    ├── rutina_list_screen.dart        # Lista, búsqueda y filtro múltiple
    ├── rutina_form_screen.dart        # Alta/edición de rutina
    ├── workout_list_screen.dart       # Lista de workouts
    ├── workout_form_screen.dart       # Alta/edición de workout
    ├── workout_player_screen.dart     # Reproductor a pantalla completa del workout
    ├── settings_screen.dart           # Configuración (modo noche, importación, extensible)
    └── import_screen.dart             # Pantalla de importación CSV
```

## Modelo de datos

### Rutina

| Campo | Tipo | Descripción |
| --- | --- | --- |
| `id` | `String` | Identificador único (timestamp) |
| `nombre` | `String` | Nombre de la rutina (requerido) |
| `duracion` | `int` | Duración total en **segundos** (suma de instrucciones si las hay). Se usa **o** este campo **o** `repeticiones` |
| `repeticiones` | `int` | Cantidad total de repeticiones (0 si no se usa; nunca junto a `duracion`) |
| `instrucciones` | `List<Instruccion>` | Pasos numerados con `texto`, `duracionSegundos` **o** `repeticiones` |
| `fotoPath` | `String?` | URL de la imagen |
| `description` | `String?` | Texto en Markdown |
| `fechaCreacion` | `DateTime` | Fecha de creación |

### Workout

| Campo | Tipo | Descripción |
| --- | --- | --- |
| `id` | `String` | Identificador único (timestamp) |
| `nombre` | `String` | Nombre del workout (requerido) |
| `descripcion` | `String?` | Texto en Markdown |
| `rutinaIds` | `List<String>` | IDs de las rutinas incluidas |
| `fechaCreacion` | `DateTime` | Fecha de creación |
| `descansoSegundos` | `int?` | Descanso propio del workout (`null` = usar el global) |

## Persistencia

Los datos se guardan localmente como JSON en `shared_preferences`:

| Clave | Contenido |
| --- | --- |
| `workout_rutinas` | Lista de rutinas |
| `workout_workouts` | Lista de workouts |
| `modo_noche` | Preferencia de tema oscuro (`bool`) |
| `descanso_global_segundos` | Descanso por defecto entre rutinas (`int`, 30 por defecto) |
| `intervalo_repeticiones_segundos` | Segundos entre repeticiones; aplica a instrucciones y rutinas por repeticiones (`int`, 3 por defecto) |
| `segundos_conteo_aviso` | Segundos antes del final para el contador grande y el aviso sutil, que suena en cada segundo (en 0 suena el tono claro); aplica a instrucciones de tiempo, rutinas con duración, preparación y descansos (no a repeticiones; `int`, 3 por defecto) |
| `leer_instrucciones` | Lee el texto de cada paso al iniciarlo; antepone «Inicio» solo al primer paso de cada rutina (`bool`, `false` por defecto) |
| `leer_repeticiones_instrucciones` | Además del texto, dice la cantidad en pasos por repeticiones (`bool`, `true` por defecto) |
| `leer_segundos_instrucciones` | Además del texto, dice la duración en pasos por tiempo (`bool`, `false` por defecto) |
| `lectura_voz` | Qué se lee: `ninguno`, `titulo`, `descripcion` o `ambos` (`titulo` por defecto; migra el antiguo `leer_descripcion_voz`) |
| `velocidad_voz` | Velocidad de la síntesis de voz (`double`, 0.9 por defecto, rango 0.5–1.5; 1.0 es normal) |

El descanso de cada workout se guarda dentro del JSON de `workout_workouts`, en el campo `descansoSegundos`.

Al ser almacenamiento local del dispositivo/navegador, **no hay sincronización entre plataformas**. Borrar los datos de la app reinicia el contenido.

### Imágenes, CORS y proxy

En Web, el navegador bloquea imágenes de servidores que no envían `Access-Control-Allow-Origin` (por ejemplo, URLs de Storyblok). En Android, algunos hosts (como Wikimedia) responden `429` a la IP del dispositivo. Por eso `widgets/imagen_remota.dart` hace **dos intentos**: en Web prueba primero el proxy y después la URL directa; en nativo prueba primero la directa y después el proxy. Si ambos fallan, muestra un ícono de imagen rota. La URL guardada siempre es la original.

Las imágenes que se muestran se guardan en la **caché de la app** (`flutter_cache_manager`, hasta 1000 archivos / 30 días), así que una vez vistas pueden mostrarse **sin internet**. Además, al iniciar (y cada vez que cambian las rutinas, por ejemplo tras un CSV) `ImageCacheService` las **descarga de fondo** con el mismo orden directo ↔ proxy, sin pedir permisos de almacenamiento. Es caché temporal: el sistema puede limpiarla y **no cambia el CSV ni el flujo por URL** (las fotos siguen siendo URLs; no se suben ni se guardan como archivos propios).

El proxy por defecto es `https://wsrv.nl/?url=` y se configura en `lib/utils/image_url.dart` con la variable `imageProxyBaseUrl`. Para usar un **proxy propio** (recomendado si querés evitar depender de un servicio público), cambiá ese valor por el de tu servicio; debe aceptar la URL destino codificada en el parámetro `url` (por ejemplo `https://images.midominio.com/?url=`). Los hosts conocidos con CORS (Unsplash, Picsum, etc.) y las rutas locales nunca se reenvían.

Si vas a montar tu propio proxy, necesitás HTTPS, una lista blanca de hosts permitidos (para evitar abusos tipo SSRF), límite de tráfico y caché. El CSV de ejemplo usa imágenes de Wikimedia; también podés descargarlas y ponerlas como recursos locales para no depender de ningún proxy.

## Android: pantalla apagada, segundo plano y permisos

El reproductor adquiere un **wake lock parcial** (`PowerManager.PARTIAL_WAKE_LOCK`)
mientras el workout está en curso. Eso mantiene la CPU activa para que los
temporizadores y los pitidos sigan funcionando **con la pantalla apagada** o con
la app en segundo plano, sin obligar a mantener la pantalla encendida. Se libera
al pausar, al salir, al terminar el workout o al destruir la actividad.

Se implementa con un `MethodChannel` (`com.example.yoga_app/wakelock`) registrado
en `MainActivity.kt`, con un servicio `NoOp` en Web/tests.

### Controles en la pantalla bloqueada

Mientras el workout está activo, `WorkoutPlayerService` muestra una notificación
de primer plano con **Anterior / Pausar-Reanudar / Siguiente** y registra una
`MediaSession`, por lo que los botones también aparecen en el widget de medios
de la pantalla bloqueada. Los botones ejecutan las mismas acciones que los de la
UI (`_anterior`, `_togglePausa` y `_siguiente`). Si estás en preparación o en un
descanso, **Siguiente salta ese descanso** y entra en la rutina, en vez de
reiniciar la cuenta del descanso. **Anterior** retrocede entre instrucciones y,
desde el primer paso, vuelve al descanso previo (o a la preparación si es la
primera rutina). La notificación se actualiza con
el nombre del workout y el paso actual, y se retira al salir o terminar.

Como la MediaSession expone `play` / `pause` / `stop`, también podés usar
**Google Assistant** mientras el workout está activo: por ejemplo *"Hey Google,
pausa el workout"* / *"reanuda el workout"* (en inglés, *"stop"* y *"start"*
también se traducen a esas acciones). `stop` **pausa** y conserva el avance; no
cierra la sesión. No hace falta permiso de micrófono: es el Assistant quien
interpreta la frase y envía la acción multimedia a la app. Las órdenes solo funcionan con la
notificación activa (permiso `POST_NOTIFICATIONS` concedido).

### Comandos de voz dentro de la app

Además de Google Assistant, el reproductor escucha el micrófono mientras el
workout está abierto (opción **Comandos de voz** en Configuración, activada por
defecto):

- **«stop»** (o *pause*) → **pausa** el workout y conserva el avance.
- **«play»** (o *start* / *resume*) → **reanuda** el entrenamiento.

También funcionan frases cortas como *«stop workout»* o *«ok play»*, y palabras
sueltas en español (*«para»*, *«reanuda»*, *«detente»*, *«continuar»*). Se
aceptan variantes que el reconocedor suele devolver por el acento (*«estop»*,
*«estap»*, *«plei»*, *«plai»*, *«pley»*). El reconocedor usa **inglés
(`en-US`)** porque las órdenes principales son palabras en inglés: con el
idioma español del dispositivo las transcribía mal. Se aceptan resultados
parciales para reaccionar sin esperar a que termine la frase.

Ajustes de fiabilidad: el silencio se cierra a los **800 ms** (antes 4 s) y,
apenas se reconoce una orden, la sesión se corta y se reinicia **en ~120 ms**
(antes se esperaba a que el plugin avisara el final de la sesión, lo que dejaba
una ventana muerta de varios segundos: por eso a veces «play» después de «stop»
no se detectaba). Una vigilancia reinicia la sesión si queda colgada sin
respuesta. Los errores se reintentan en 500 ms, y los `busy` en 250 ms para no
perder la orden siguiente. Ese pitido es del reconocimiento del sistema (no de
los sonidos del workout): mientras la escucha está activa se silencian
temporalmente los streams que puede usar (`SYSTEM`, `NOTIFICATION`, `RING` y
`DTMF`) y se restauran al salir o terminar el workout. `STREAM_MUSIC` nunca se
toca: es donde suenan los pitidos y la voz del entrenamiento. El único pitido al
usar comandos es una **confirmación corta y deliberada** que suena solo si la
orden pausó o reanudó de verdad.

Los comandos **también funcionan con la pantalla bloqueada**. El servicio en
primer plano del reproductor declara el tipo `microphone` además de
`mediaPlayback`, y el wake lock mantiene la cuenta activa; por eso se puede decir
*«stop»*/*«play»* con el teléfono bloqueado y el reproductor sigue visible en la
pantalla de bloqueo con **Anterior / Pausar-Reanudar / Siguiente** (tocar el
reproductor abre la app). La escucha se detiene al salir, al terminar el workout
o al desactivar la opción. La primera vez se pide `RECORD_AUDIO` en runtime; si
se rechaza, el workout sigue funcionando con los botones y con Google Assistant.
En Web no se usa el micrófono.

Android 13+ exige permiso para mostrar notificaciones: la primera vez que se
inicia un workout se pide `POST_NOTIFICATIONS`. Si se rechaza, el entrenamiento
sigue funcionando (incluido el wake lock), pero no habrá controles en la pantalla
bloqueada hasta habilitar las notificaciones desde Ajustes.

Permisos declarados en `android/app/src/main/AndroidManifest.xml`:

| Permiso | Motivo |
| --- | --- |
| `android.permission.INTERNET` | Cargar fotos remotas y el proxy de imágenes en builds release. |
| `android.permission.WAKE_LOCK` | Mantener la cuenta activa con la pantalla apagada. Es un permiso *normal*: no se solicita en runtime. |
| `android.permission.POST_NOTIFICATIONS` | Mostrar la notificación con los controles (se pide en runtime en Android 13+). |
| `android.permission.FOREGROUND_SERVICE` | Ejecutar el servicio del reproductor. |
| `android.permission.FOREGROUND_SERVICE_MEDIA_PLAYBACK` | Tipo de foreground service para el reproductor en Android 14+. |
| `android.permission.FOREGROUND_SERVICE_MICROPHONE` | Permite seguir reconociendo la voz desde el foreground service con la pantalla bloqueada (Android 14+). |
| `android.permission.RECORD_AUDIO` | Comandos de voz «stop»/«play» dentro de la app (se pide en runtime; se puede desactivar en Configuración). |

**No se declaran permisos de almacenamiento** (`READ_EXTERNAL_STORAGE`,
`WRITE_EXTERNAL_STORAGE`, `MANAGE_EXTERNAL_STORAGE`). La importación de CSV usa
el *Storage Access Framework* de `file_picker`, que no requiere permisos de
archivos y es lo que Google Play recomienda.

Antes de publicar en Google Play también hay que:

1. Reemplazar el `applicationId` `com.example.yoga_app` por un identificador propio.
2. Configurar un *signing config* de release con una clave de upload real (hoy se
   reutiliza la clave de debug, que Play no acepta).
3. Generar un AAB (`flutter build appbundle`) y completar la ficha de la tienda.

## Dependencias principales

- `provider` — manejo de estado (`ChangeNotifier` + `Consumer`).
- `shared_preferences` — persistencia local.
- `flutter_markdown` — renderizado de Markdown.
- `flutter_tts` — lectura en voz alta del sistema.
- `audioplayers` — pitidos de aviso y fin generados como WAV en código.
- `file_picker` — selección de archivos CSV en Web y Android.

## Comandos útiles

```bash
flutter pub get          # Instalar dependencias
flutter analyze          # Analizar el código
flutter build web        # Compilar para web
flutter build apk        # Compilar APK de Android
flutter clean            # Limpiar artefactos de build
```

## Repositorio

`git@gitlab.com:tool-a/rutina-workout.git`
