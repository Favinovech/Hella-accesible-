import 'package:flutter/material.dart';

/// Una estación del recorrido (corresponde a una baliza BLE en el sitio real).
class Station {
  final String hint;       // pista de orientación hacia el punto
  final String narration;  // texto de narración (modo lectura / TTS)

  /// Ruta dentro de assets/ al archivo MP3, p.ej.:
  ///   'audio/machu_picchu/station_01.mp3'
  /// Deja en null si aún no tienes el archivo. El recorrido usará
  /// una simulación animada hasta que lo agregues.
  final String? audioAsset;

  const Station({
    required this.hint,
    required this.narration,
    this.audioAsset,
  });
}

/// Un atractivo turístico (museo o sitio arqueológico).
class Place {
  final String name;
  final String subtitle; // p. ej. "Ciudadela de los Incas"
  final String location; // p. ej. "Cusco, Valle Sagrado"
  final String typeLabel; // p. ej. "Sitio Arqueológico"
  final String region; // breve descripción/etiqueta
  final bool worldHeritage;
  final bool isMuseum;
  final Color tint; // color de respaldo si no hay foto
  final IconData icon; // ícono de respaldo si no hay foto
  final List<Station> stations;

  /// Ruta dentro de assets/ a la foto del lugar, p. ej.:
  ///   'images/machu_picchu/machu_picchu.jpg'
  /// Déjalo en null si aún no tienes la foto: se mostrará el color + ícono
  /// de respaldo en su lugar.
  final String? imageAsset;

  const Place({
    required this.name,
    required this.subtitle,
    required this.location,
    required this.typeLabel,
    required this.region,
    this.worldHeritage = false,
    this.isMuseum = false,
    required this.tint,
    required this.icon,
    this.stations = const [],
    this.imageAsset,
  });
}

/// Recorrido de ejemplo para Machu Picchu (8 estaciones).
// ── Rutas de audio ──────────────────────────────────────────────────────────
// Coloca los MP3 en assets/audio/<lugar>/station_XX.mp3
// Formato recomendado: MP3 · 128 kbps · mono · 44.1 kHz
// Duración típica por narración: 30 – 90 segundos
// ────────────────────────────────────────────────────────────────────────────

const _machuStations = [
  Station(
    hint: 'Sigue el sonido del agua hasta el final del pasillo.',
    narration:
        'Esta pared está hecha de piedras encajadas sin mezcla. Son tan altas como dos personas.',
    audioAsset: 'audio/machu_picchu/station_01.mp3',
  ),
  Station(
    hint: 'Gira a la derecha y avanza unos pasos hacia la plataforma.',
    narration:
        'Aquí los incas observaban el sol para saber cuándo sembrar. Es el Intihuatana, el reloj solar.',
    audioAsset: 'audio/machu_picchu/station_02.mp3',
  ),
  Station(
    hint: 'Continúa de frente; el suelo se vuelve plano.',
    narration:
        'Estás en la plaza principal. A tu alrededor se distribuían los sectores agrícola y urbano.',
    audioAsset: 'audio/machu_picchu/station_03.mp3',
  ),
  Station(
    hint: 'Sube despacio los escalones a tu izquierda.',
    narration:
        'El Templo del Sol tiene una ventana alineada con el solsticio de invierno.',
    audioAsset: 'audio/machu_picchu/station_04.mp3',
  ),
  Station(
    hint: 'Avanza hacia la brisa que viene del mirador.',
    narration:
        'Desde este mirador se ve toda la ciudadela y la montaña Huayna Picchu al fondo.',
    audioAsset: 'audio/machu_picchu/station_05.mp3',
  ),
  Station(
    hint: 'Baja con cuidado; hay un descanso a tu derecha.',
    narration:
        'Las terrazas agrícolas evitaban la erosión y permitían cultivar en la ladera.',
    audioAsset: 'audio/machu_picchu/station_06.mp3',
  ),
  Station(
    hint: 'Sigue el muro con tu mano hasta la siguiente sala.',
    narration:
        'Este recinto era de uso ceremonial. La acústica amplifica el sonido del viento.',
    audioAsset: 'audio/machu_picchu/station_07.mp3',
  ),
  Station(
    hint: 'Estás llegando al final del recorrido.',
    narration:
        'Has completado la visita. Machu Picchu fue construido en el siglo XV y redescubierto en 1911.',
    audioAsset: 'audio/machu_picchu/station_08.mp3',
  ),
];

/// Sitios arqueológicos.
final List<Place> centrosArqueologicos = [
  const Place(
    name: 'Machu Picchu',
    subtitle: 'Ciudadela de los Incas',
    location: 'Cusco, Valle Sagrado',
    typeLabel: 'Sitio Arqueológico',
    region: 'Cusco, Perú',
    worldHeritage: true,
    tint: Color(0xFF4E7D5A),
    icon: Icons.terrain,
    stations: _machuStations,
    imageAsset: 'images/machu_picchu/machu_picchu.jpg',
  ),
  const Place(
    name: 'Chavín de Huántar',
    subtitle: 'Centro ceremonial Chavín',
    location: 'Áncash',
    typeLabel: 'Sitio Arqueológico',
    region: 'Áncash · 1200 a.C.',
    tint: Color(0xFF7A6A53),
    icon: Icons.account_balance,
  ),
  const Place(
    name: 'Chan Chan',
    subtitle: 'Ciudad de barro',
    location: 'La Libertad',
    typeLabel: 'Sitio Arqueológico',
    region: 'La Libertad · Ciudad de barro',
    tint: Color(0xFFB08A5A),
    icon: Icons.location_city,
  ),
  const Place(
    name: 'Caral',
    subtitle: 'La civilización más antigua de América',
    location: 'Barranca',
    typeLabel: 'Sitio Arqueológico',
    region: 'Barranca · La más antigua',
    tint: Color(0xFFC2A36B),
    icon: Icons.foundation,
  ),
  const Place(
    name: 'Kuélap',
    subtitle: 'Fortaleza en las nubes',
    location: 'Amazonas',
    typeLabel: 'Sitio Arqueológico',
    region: 'Amazonas · Fortaleza en nubes',
    tint: Color(0xFF5C7A6A),
    icon: Icons.castle,
  ),
  const Place(
    name: 'Choquequirao',
    subtitle: 'La hermana perdida de Machu Picchu',
    location: 'Cusco',
    typeLabel: 'Sitio Arqueológico',
    region: 'Cusco · La hermana perdida',
    tint: Color(0xFF6E8B74),
    icon: Icons.landscape,
  ),
];

/// Museos.
final List<Place> museos = [
  const Place(
    name: 'MALI · Museo de Arte de Lima',
    subtitle: 'Arte peruano de todas las épocas',
    location: 'Lima, Perú',
    typeLabel: 'Museo',
    region: 'Lima, Perú',
    isMuseum: true,
    tint: Color(0xFFB5341F),
    icon: Icons.museum,
  ),
  const Place(
    name: 'Museo Larco',
    subtitle: 'Arte precolombino',
    location: 'Lima',
    typeLabel: 'Museo',
    region: 'Pueblo Libre · Arte Precolombino',
    isMuseum: true,
    tint: Color(0xFF8A5A44),
    icon: Icons.museum,
  ),
  const Place(
    name: 'Tumbas Reales de Sipán',
    subtitle: 'El Señor de Sipán',
    location: 'Lambayeque',
    typeLabel: 'Museo',
    region: 'Lambayeque · El Señor de Sipán',
    isMuseum: true,
    tint: Color(0xFFC79A3B),
    icon: Icons.diamond,
  ),
  const Place(
    name: 'Museo de la Nación',
    subtitle: 'Historia del Perú',
    location: 'San Borja',
    typeLabel: 'Museo',
    region: 'San Borja · Historia del Perú',
    isMuseum: true,
    tint: Color(0xFF5A6B8A),
    icon: Icons.account_balance,
  ),
  const Place(
    name: 'Museo Santuarios Andinos',
    subtitle: 'La momia Juanita',
    location: 'Arequipa',
    typeLabel: 'Museo',
    region: 'Arequipa · Momia Juanita',
    isMuseum: true,
    tint: Color(0xFF6E5A8A),
    icon: Icons.ac_unit,
  ),
];

/// Fortaleza ceremonial inca (también aparece en búsquedas y rutas guardadas).
const sacsayhuaman = Place(
  name: 'Sacsayhuamán',
  subtitle: 'Fortaleza ceremonial inca',
  location: 'Cusco, Perú',
  typeLabel: 'Fortaleza Inca',
  region: 'Cusco, Perú · Fortaleza Inca',
  tint: Color(0xFF6B7A5A),
  icon: Icons.terrain,
);

/// Resultados de la pantalla "Navegar".
final List<Place> resultadosBusqueda = [
  centrosArqueologicos[0], // Machu Picchu
  sacsayhuaman,
  museos[1], // Museo Larco
];
