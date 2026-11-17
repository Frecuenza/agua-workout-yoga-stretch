# Workout App

Aplicación Flutter (prototipo) para gestionar **rutinas de ejercicio** y agruparlas en **workouts**. Sirve para cualquier disciplina: yoga, entrenamiento de fuerza, cardio, etc. Funciona en **Android** y en **Web** (Chrome).

## Características

- **Rutinas** (CRUD completo): nombre, duración (con selector rápido MIN/SEG), repeticiones, URL de foto y descripción en **Markdown**.
  - Al guardar, es obligatorio ingresar **duración o repeticiones** (al menos una).
  - La descripción se muestra formateada por defecto; al tocar "Editar" se ve el código Markdown y el botón ojo 👁️ permite previsualizar.
- **Workouts** (CRUD completo): nombre, descripción Markdown y selección múltiple de rutinas.
  - Una rutina puede pertenecer a **varios workouts**.
  - Se pueden agregar rutinas a workouts desde la lista (botón ➕) o desde el formulario de la rutina.
  - **Selección múltiple**: desde el icono ☑️ del AppBar se activa el modo selección; marcá varias rutinas y con el botón "Agregar a workouts" las incorporás de una vez a uno o más workouts.
  - Al eliminar una rutina, también se quita de todos los workouts.
- **Orden personalizado**: las rutinas nuevas se insertan al principio de la lista y se pueden reordenar arrastrando el ícono ⋮≡ (a la izquierda de cada fila). El orden se guarda localmente y se respeta incluso con búsqueda/filtro activo.
- **Búsqueda y filtros** en la lista de rutinas:
  - Buscador en vivo (sin presionar Enter) por nombre de rutina o de workout.
  - Filtro múltiple por workouts (ícono de embudo en la misma fila del buscador).
- **Reproductor de workouts**: botón ▶ en cada workout que abre una pantalla a pantalla completa con la imagen grande, el nombre y la descripción Markdown de cada rutina, en el orden guardado. Incluye **Siguiente/Anterior**, **avance automático** con cuenta regresiva (solo para rutinas con duración; las de repeticiones requieren avance manual) y pantalla final de "Workout completado".
- **Descanso entre rutinas**: se configura globalmente en "Config." (por defecto 30 segundos). La **primera vez** que se da ▶ aparece un diálogo para ajustarlo; las siguientes veces el workout arranca directo con el valor guardado. Durante la reproducción se puede cambiar con **Modificar**. El valor elegido se guarda **por workout**. Entre rutinas se muestra una pantalla de descanso con cuenta regresiva y opción de saltarlo.
- **Modo noche**: se activa desde la pestaña "Config." y se guarda la preferencia.
- **Persistencia local** con `shared_preferences` (JSON). No requiere backend.
- Imagen con **frame 1:1** (400×400) centrado en el formulario.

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
│   ├── rutina.dart                    # Modelo Rutina + toJson/fromJson
│   └── workout.dart                   # Modelo Workout + copyWith + toJson/fromJson
├── services/
│   ├── rutina_service.dart            # CRUD de rutinas en SharedPreferences
│   ├── workout_service.dart           # CRUD de workouts + gestión de pertenencias
│   ├── theme_service.dart             # Preferencia de modo noche
│   └── config_service.dart            # Descanso global entre rutinas
├── utils/
│   └── image_url.dart                 # Proxy CORS automático para imágenes en Web
└── screens/
    ├── home_screen.dart               # Navegación inferior (Workouts / Rutinas / Config.)
    ├── rutina_list_screen.dart        # Lista, búsqueda y filtro múltiple
    ├── rutina_form_screen.dart        # Alta/edición de rutina
    ├── workout_list_screen.dart       # Lista de workouts
    ├── workout_form_screen.dart       # Alta/edición de workout
    ├── workout_player_screen.dart     # Reproductor a pantalla completa del workout
    └── settings_screen.dart           # Configuración (modo noche, extensible)
```

## Modelo de datos

### Rutina

| Campo | Tipo | Descripción |
| --- | --- | --- |
| `id` | `String` | Identificador único (timestamp) |
| `nombre` | `String` | Nombre de la rutina (requerido) |
| `duracion` | `int` | Valor numérico tal cual se ingresó |
| `esSegundos` | `bool` | `false` = minutos, `true` = segundos |
| `repeticiones` | `int` | Cantidad de repeticiones (0 si no se usa) |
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

El descanso de cada workout se guarda dentro del JSON de `workout_workouts`, en el campo `descansoSegundos`.

Al ser almacenamiento local del dispositivo/navegador, **no hay sincronización entre plataformas**. Borrar los datos de la app reinicia el contenido.

### Imágenes y CORS en Web

Flutter Web (CanvasKit) descarga las imágenes con el navegador, que bloquea las respuestas de servidores que no envían `Access-Control-Allow-Origin` (por ejemplo, URLs de Storyblok). Para que cualquier URL pegada funcione, `utils/image_url.dart` reenvía automáticamente esas imágenes por el proxy público `wsrv.nl`, que sí agrega el header CORS. Es transparente: se guarda la URL original y solo se reescribe al mostrarla en Web. En Android se usa la URL directa. Los hosts conocidos con CORS (Unsplash, Picsum, etc.) no se reenvían.

## Dependencias principales

- `provider` — manejo de estado (`ChangeNotifier` + `Consumer`).
- `shared_preferences` — persistencia local.
- `flutter_markdown` — renderizado de Markdown.
- `image_picker` / `path_provider` — soporte para imágenes (la UI actual usa URL).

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
