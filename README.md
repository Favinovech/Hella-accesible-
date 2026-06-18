# Huella Sonora — App Flutter

Prototipo funcional de la app de turismo accesible por audio para personas con
discapacidad visual. Implementa las pantallas del Figma con navegación y, sobre
todo, con la **accesibilidad ya conectada** (lector de pantalla, alto contraste,
tamaño de fuente y velocidad de voz funcionando de verdad).

## Cómo ejecutarlo

Este repo contiene `lib/` y `pubspec.yaml`. Para correrlo necesitas generar la
estructura de plataforma de Flutter una sola vez:

```bash
# 1) Crea un proyecto Flutter vacío en una carpeta nueva
flutter create huella_sonora
cd huella_sonora

# 2) Reemplaza el contenido de lib/ y el pubspec.yaml por los de este paquete
#    (copia lib/*.dart y pubspec.yaml encima)

# 3) Instala dependencias y corre
flutter pub get
flutter run
```

Requiere **Flutter 3.16+** (Dart 3.2+).

## Estructura

```
lib/
  main.dart      → entrada; estado global, tema y escala de fuente
  core.dart      → paleta, AppSettings (accesibilidad), temas claro/alto contraste
  models.dart    → modelos Place y Station + datos de ejemplo (Machu Picchu, museos…)
  screens.dart   → todas las pantallas y widgets compartidos
```

## Pantallas incluidas

Login · Inicio (búsqueda por voz + categorías) · Lista por categoría
(Centros Arqueológicos / Museos) · Detalle del lugar (Descargar audios /
Iniciar Recorrido) · **Recorrido por estaciones** (núcleo de la experiencia) ·
Perfil · Editar Perfil · **Ajustes de accesibilidad**. Botón **SOS** presente
en las pantallas clave.

## Accesibilidad (ya funcionando)

- **Alto contraste**: cambia toda la app a tema oscuro de máximo contraste.
- **Tamaño de fuente**: escala el texto de toda la app en tiempo real.
- **Velocidad de la voz**: afecta el avance de la narración en el recorrido.
- **Modo lectura**: muestra el texto de cada narración.
- **Lector de pantalla**: etiquetas `Semantics` en botones, tarjetas y controles
  (compatible con TalkBack / VoiceOver).
- **Objetivos táctiles grandes** en todos los controles principales.

## Qué falta enchufar (marcado con `TODO` en el código)

1. **Audio real** — reemplazar el temporizador del recorrido por `audioplayers`
   (audios descargados) y/o `flutter_tts` (modo lectura por voz). Respeta el
   ajuste de velocidad de voz.
2. **Balizas BLE** — integrar `flutter_beacon`: cada estación corresponde a una
   baliza; al entrar en su zona de proximidad, avanzar de estación y reproducir
   la narración (en vez de los botones anterior/siguiente).
3. **Login con Google** — integrar `google_sign_in` en el botón del login.
4. **Imágenes reales** — colocar las fotos de los sitios en `assets/images/` y
   reemplazar los placeholders de color.

Las dependencias ya están listadas (comentadas) en `pubspec.yaml`.
