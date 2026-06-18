import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'core.dart';
import 'models.dart';

// =============================================================================
//  BOTÓN FÍSICO DE VOLUMEN (Android) — abre el asistente de voz
// =============================================================================

/// Escucha el botón de bajar volumen (interceptado en MainActivity.kt) para
/// activar el asistente de voz sin necesidad de tocar la pantalla. Requiere
/// dos pulsaciones seguidas (como un doble toque) para no disparar el
/// asistente cada vez que el usuario solo quiere bajar el volumen.
class VolumeButtonService {
  VolumeButtonService._();
  static final instance = VolumeButtonService._();

  static const _channel = EventChannel('huella_sonora/volume_button');
  static const _doublePressWindow = Duration(milliseconds: 600);

  StreamSubscription<dynamic>? _sub;
  DateTime? _lastPress;

  void start(VoidCallback onDoubleVolumeDown) {
    _sub ??= _channel.receiveBroadcastStream().listen((event) {
      if (event != 'volume_down') return;
      final now = DateTime.now();
      final last = _lastPress;
      if (last != null && now.difference(last) <= _doublePressWindow) {
        _lastPress = null;
        onDoubleVolumeDown();
      } else {
        _lastPress = now;
      }
    });
  }

  void stop() {
    _sub?.cancel();
    _sub = null;
    _lastPress = null;
  }
}

// =============================================================================
//  SERVICIO DE TEXTO A VOZ — lector real para el modo lectura / narración
//  de estaciones sin audio grabado (audioAsset == null).
// =============================================================================

class TtsService {
  TtsService._();
  static final instance = TtsService._();

  final _tts = FlutterTts();
  bool _ready = false;
  bool _speaking = false;

  // Token de generación: cada speak()/stop() lo incrementa. Como speak() es
  // asíncrono (varios await antes de llamar a _tts.speak), un stop() — o un
  // speak() más nuevo — puede colarse antes de que el anterior termine de
  // prepararse. Sin esto, la llamada vieja igual termina sonando después
  // del stop(), cruzándose con el audio del recorrido que se acaba de
  // iniciar. Si la generación cambió mientras esperábamos, abortamos.
  int _generation = 0;

  bool get isSpeaking => _speaking;

  Future<void> _ensureInit() async {
    if (_ready) return;
    await _tts.setLanguage('es-ES');
    await _tts.awaitSpeakCompletion(true);
    _tts.setStartHandler(() => _speaking = true);
    _tts.setCancelHandler(() => _speaking = false);
    _tts.setErrorHandler((_) => _speaking = false);
    _ready = true;
  }

  /// Lee [text] en voz alta. [speed] es el multiplicador de velocidad del
  /// usuario (0.5–2.0); se traduce al rango 0.0–1.0 que espera flutter_tts.
  Future<void> speak(String text, {double speed = 1.0, void Function()? onDone}) async {
    final myGen = ++_generation;
    await _ensureInit();
    if (myGen != _generation) return;
    await _tts.stop();
    if (myGen != _generation) return;
    await _tts.setSpeechRate((0.45 * speed).clamp(0.1, 1.0));
    if (myGen != _generation) return;
    _tts.setCompletionHandler(() {
      _speaking = false;
      onDone?.call();
    });
    if (myGen != _generation) return;
    await _tts.speak(text);
  }

  Future<void> stop() async {
    _generation++;
    await _tts.stop();
    _speaking = false;
  }
}

// =============================================================================
//  SERVICIO DE VOZ (singleton)
// =============================================================================

class VoiceService {
  VoiceService._();
  static final instance = VoiceService._();

  final _stt = SpeechToText();
  bool _initialized = false;
  String? _spanishLocale;

  // El motor de reconocimiento en el dispositivo (SODA) puede reportar
  // "error_speech_timeout" en menos de 1.5 s si no detecta voz de inmediato
  // — mucho antes de que listenFor/pauseFor entren en juego. Este handler,
  // asignado por cada intento de escucha, permite reintentar en silencio en
  // vez de que el usuario simplemente vea que "no funcionó".
  void Function(String error)? _pendingErrorHandler;

  bool get isListening => _stt.isListening;
  bool get isAvailable => _stt.isAvailable;

  Future<bool> ensureInit() async {
    if (_initialized) return true;
    _initialized = await _stt.initialize(
      onError: (e) {
        debugPrint('Voice error: ${e.errorMsg}');
        _pendingErrorHandler?.call(e.errorMsg);
      },
      onStatus: (s) => debugPrint('Voice status: $s'),
    );
    if (_initialized) {
      // Busca un locale en español; si no hay, usa el del dispositivo.
      final locales = await _stt.locales();
      _spanishLocale = locales
          .map((l) => l.localeId)
          .where((id) => id.toLowerCase().startsWith('es'))
          .firstOrNull;
    }
    return _initialized;
  }

  /// Escucha y entrega el resultado final a [onResult]. Si el reconocedor
  /// no detecta voz a tiempo (típico al empezar a escuchar justo cuando el
  /// usuario todavía está pensando qué decir), reintenta automáticamente
  /// hasta [maxRetries] veces antes de avisar con `words: ''`.
  Future<void> listen({
    required void Function(String words, bool isFinal) onResult,
    int maxRetries = 2,
  }) async {
    if (!await ensureInit()) {
      onResult('', true);
      return;
    }
    await _listenAttempt(onResult: onResult, retriesLeft: maxRetries);
  }

  Future<void> _listenAttempt({
    required void Function(String words, bool isFinal) onResult,
    required int retriesLeft,
  }) async {
    if (_stt.isListening) await _stt.stop();
    var done = false;

    _pendingErrorHandler = (error) {
      if (done) return;
      done = true;
      _pendingErrorHandler = null;
      final retryable =
          error.contains('error_speech_timeout') || error.contains('error_no_match');
      if (retryable && retriesLeft > 0) {
        Future.delayed(
            const Duration(milliseconds: 250),
            () => _listenAttempt(onResult: onResult, retriesLeft: retriesLeft - 1));
      } else {
        onResult('', true);
      }
    };

    await _stt.listen(
      onResult: (SpeechRecognitionResult r) {
        if (r.finalResult) {
          done = true;
          _pendingErrorHandler = null;
        }
        onResult(r.recognizedWords, r.finalResult);
      },
      listenOptions: SpeechListenOptions(
        localeId: _spanishLocale,
        // Más tiempo para terminar la frase y más tolerancia a pausas
        // naturales al hablar, para que el reconocimiento no corte al
        // usuario a mitad de un nombre de lugar o comando largo.
        listenFor: const Duration(seconds: 12),
        pauseFor: const Duration(seconds: 3),
        partialResults: true,
        cancelOnError: true,
        // "dictation" reconoce mejor frases naturales (nombres de lugares,
        // comandos largos) que el modo "confirmation" pensado para
        // comandos cortos tipo sí/no.
        listenMode: ListenMode.dictation,
      ),
    );
  }

  Future<void> stop() => _stt.stop();
  Future<void> cancel() => _stt.cancel();
}

// =============================================================================
//  COMANDOS DE VOZ
// =============================================================================

sealed class VoiceCmd {}

/// Abrir la pantalla de detalle de un lugar específico.
class VoiceCmdOpenPlace extends VoiceCmd {
  final Place place;
  VoiceCmdOpenPlace(this.place);
}

/// Abrir una categoría (museos o centros arqueológicos).
class VoiceCmdOpenCategory extends VoiceCmd {
  final String cat; // 'museos' | 'arqueologicos'
  VoiceCmdOpenCategory(this.cat);
}

/// Navegar a una pestaña de la barra inferior.
class VoiceCmdGoTab extends VoiceCmd {
  final int index; // 0=Inicio 1=Perfil 2=Ajustes
  VoiceCmdGoTab(this.index);
}

/// Control durante el recorrido de audio.
class VoiceCmdTour extends VoiceCmd {
  final String action; // 'siguiente' | 'anterior' | 'repetir' | 'play' | 'pausa'
  VoiceCmdTour(this.action);
}

/// Abrir rutas guardadas.
class VoiceCmdSavedRoutes extends VoiceCmd {}

/// Descargar audios del lugar abierto (uso offline).
class VoiceCmdDownload extends VoiceCmd {}

/// Iniciar el recorrido del lugar abierto.
class VoiceCmdStartTour extends VoiceCmd {}

/// Guardar o quitar de guardados el lugar abierto.
class VoiceCmdSave extends VoiceCmd {}

/// Pedir ayuda / activar el botón SOS.
class VoiceCmdSos extends VoiceCmd {}

/// Comando no reconocido.
class VoiceCmdUnknown extends VoiceCmd {
  final String text;
  VoiceCmdUnknown(this.text);
}

/// Quita tildes/diéresis para que el reconocimiento de voz no falle por
/// pequeñas variaciones ("atrás" vs "atras", "perú" vs "peru", etc.).
String stripAccents(String s) {
  const from = 'áéíóúüñ';
  const to = 'aeiouun';
  final buffer = StringBuffer();
  for (final ch in s.split('')) {
    final idx = from.indexOf(ch);
    buffer.write(idx == -1 ? ch : to[idx]);
  }
  return buffer.toString();
}

/// Distancia de edición (Levenshtein) entre dos palabras, usada para
/// tolerar pequeños errores del reconocimiento de voz al detectar nombres
/// de lugares (p. ej. "Choquequirau" en vez de "Choquequirao").
int _levenshtein(String a, String b) {
  if (a == b) return 0;
  if (a.isEmpty) return b.length;
  if (b.isEmpty) return a.length;
  var prev = List<int>.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final curr = List<int>.filled(b.length + 1, 0);
    curr[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final cost = a[i - 1] == b[j - 1] ? 0 : 1;
      curr[j] = [
        prev[j] + 1, // borrar
        curr[j - 1] + 1, // insertar
        prev[j - 1] + cost, // sustituir
      ].reduce((x, y) => x < y ? x : y);
    }
    prev = curr;
  }
  return prev[b.length];
}

/// ¿Alguna palabra de [text] coincide con [needle] (exacta o muy parecida)?
/// La tolerancia crece con el largo de la palabra para no generar falsos
/// positivos en palabras cortas.
bool _fuzzyContains(String text, String needle) {
  final tolerance = needle.length >= 8 ? 2 : (needle.length >= 5 ? 1 : 0);
  for (final w in text.split(RegExp(r'\s+'))) {
    if (w.isEmpty) continue;
    if (w == needle) return true;
    if (tolerance > 0 && _levenshtein(w, needle) <= tolerance) return true;
  }
  return false;
}

/// Interpreta el texto reconocido y devuelve el comando correspondiente.
VoiceCmd parseVoiceCmd(String raw) {
  final original = raw.trim();
  final t = stripAccents(original.toLowerCase());
  if (t.isEmpty) return VoiceCmdUnknown('');

  // ── Acciones sobre el lugar abierto (se evalúan antes que el control de
  //    recorrido porque frases como "iniciar recorrido" contienen palabras
  //    sueltas — "iniciar" — que también dispara el comando "play") ─────────
  if (RegExp(r'\bdescargar\b|\bdescarga\b|\bdescargar audios?\b').hasMatch(t)) {
    return VoiceCmdDownload();
  }
  if (RegExp(
          r'\biniciar( el)? recorrido\b|\bempezar( el)? recorrido\b|\bcomenzar( el)? recorrido\b|\bempieza( el)? recorrido\b')
      .hasMatch(t)) {
    return VoiceCmdStartTour();
  }
  if (RegExp(r'\bguardar ruta\b|\bguardar\b|\bquitar de guardados\b|\bfavorito\b')
      .hasMatch(t)) {
    return VoiceCmdSave();
  }
  if (RegExp(r'\bsos\b|\bayuda\b|\bemergencia\b|\bsocorro\b').hasMatch(t)) {
    return VoiceCmdSos();
  }

  // ── Control de recorrido ──────────────────────────────────────────────────
  if (RegExp(r'\bsiguiente\b|\badelante\b|\bnext\b').hasMatch(t)) {
    return VoiceCmdTour('siguiente');
  }
  if (RegExp(r'\banterior\b|\batras\b|\bvolver\b|\bprevio\b').hasMatch(t)) {
    return VoiceCmdTour('anterior');
  }
  if (RegExp(r'\brepetir?\b|\brepite\b|\botra vez\b|\bde nuevo\b').hasMatch(t)) {
    return VoiceCmdTour('repetir');
  }
  if (RegExp(r'\bpausar?\b|\bdetener\b|\bparar?\b|\bstop\b').hasMatch(t)) {
    return VoiceCmdTour('pausa');
  }
  if (RegExp(r'\breproducir\b|\bplay\b|\bcontinuar\b|\bescuchar\b|\biniciar\b')
      .hasMatch(t)) {
    return VoiceCmdTour('play');
  }

  // ── Navegación de pestañas ────────────────────────────────────────────────
  if (RegExp(r'\binicio\b|\bhome\b|\bprincipal\b').hasMatch(t)) {
    return VoiceCmdGoTab(0);
  }
  if (RegExp(r'\bperfil\b|\bcuenta\b|\busuario\b').hasMatch(t)) {
    return VoiceCmdGoTab(1);
  }
  if (RegExp(r'\bajustes?\b|\bconfiguracion\b|\baccesibilidad\b').hasMatch(t)) {
    return VoiceCmdGoTab(2);
  }
  if (RegExp(r'\bguardadas?\b|\bfavoritos?\b|\brutas guardadas\b').hasMatch(t)) {
    return VoiceCmdSavedRoutes();
  }

  // ── Categorías ────────────────────────────────────────────────────────────
  if (RegExp(r'\bmuseos?\b|\bmuseum\b').hasMatch(t)) {
    return VoiceCmdOpenCategory('museos');
  }
  if (RegExp(r'\barqueolog|\bruinas?\b|\bcentros? arqueol').hasMatch(t)) {
    return VoiceCmdOpenCategory('arqueologicos');
  }

  // ── Lugares específicos (con tolerancia a errores de reconocimiento) ──────
  final allPlaces = <Place>[
    ...centrosArqueologicos,
    ...museos,
    sacsayhuaman,
  ];
  // Deduplicar por nombre
  final seen = <String>{};
  final unique = allPlaces.where((p) => seen.add(p.name)).toList();

  // Palabras clave ignoradas al comparar
  const stopWords = {'de', 'del', 'la', 'el', 'los', 'las', 'y', 'peru'};

  for (final place in unique) {
    final nameWords = stripAccents(place.name.toLowerCase())
        .split(RegExp(r'[\s·\-·]+'))
        .where((w) => w.length > 3 && !stopWords.contains(w))
        .toList();
    if (nameWords.any((w) => t.contains(w) || _fuzzyContains(t, w))) {
      return VoiceCmdOpenPlace(place);
    }
  }

  return VoiceCmdUnknown(original);
}

// =============================================================================
//  WIDGET: BOTTOM SHEET DE ESCUCHA
// =============================================================================

/// Muestra el bottom sheet de reconocimiento de voz y ejecuta [onCmd] con el
/// resultado. Usar [showVoiceSheet] para mostrarlo.
class VoiceSheet extends StatefulWidget {
  final void Function(VoiceCmd) onCmd;
  const VoiceSheet({super.key, required this.onCmd});

  @override
  State<VoiceSheet> createState() => _VoiceSheetState();
}

class _VoiceSheetState extends State<VoiceSheet> {
  final _svc = VoiceService.instance;
  String _text = '';
  bool _dispatched = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _startListening());
  }

  @override
  void dispose() {
    if (!_dispatched) _svc.cancel();
    super.dispose();
  }

  Future<void> _startListening() async {
    setState(() {
      _text = '';
      _dispatched = false;
    });
    await _svc.listen(
      onResult: (words, isFinal) {
        if (!mounted) return;
        setState(() => _text = words);
        if (isFinal && words.isNotEmpty && !_dispatched) {
          _dispatched = true;
          final cmd = parseVoiceCmd(words);
          Navigator.of(context).pop();
          widget.onCmd(cmd);
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 36),
      decoration: const BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          // Ícono animado: amarillo cuando espera, morado cuando reconoce
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: _text.isEmpty ? AppColors.yellow : AppColors.purpleA,
              shape: BoxShape.circle,
            ),
            child: Icon(
              _text.isEmpty ? Icons.mic : Icons.graphic_eq,
              size: 36,
              color: _text.isEmpty ? AppColors.ink : Colors.white,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _text.isEmpty ? 'Escuchando…' : 'Reconociendo…',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Text(
              key: ValueKey(_text),
              _text.isEmpty
                  ? 'Di el nombre de un lugar, categoría o comando'
                  : '"$_text"',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _text.isEmpty ? Colors.white54 : AppColors.yellow,
                fontSize: 14,
                height: 1.3,
              ),
            ),
          ),
          const SizedBox(height: 20),
          // Chips de ejemplo
          const Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              _VoiceHintChip('Machu Picchu'),
              _VoiceHintChip('Museos'),
              _VoiceHintChip('Arqueológicos'),
              _VoiceHintChip('Siguiente'),
              _VoiceHintChip('Anterior'),
              _VoiceHintChip('Repetir'),
              _VoiceHintChip('Perfil'),
              _VoiceHintChip('Ajustes'),
              _VoiceHintChip('Iniciar recorrido'),
              _VoiceHintChip('Descargar audios'),
              _VoiceHintChip('Guardar ruta'),
              _VoiceHintChip('Ayuda / SOS'),
            ],
          ),
          const SizedBox(height: 20),
          TextButton(
            onPressed: () {
              _svc.cancel();
              if (mounted) Navigator.of(context).pop();
            },
            child: const Text(
              'Cancelar',
              style: TextStyle(color: Colors.white54, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}

class _VoiceHintChip extends StatelessWidget {
  final String label;
  const _VoiceHintChip(this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white24),
      ),
      child: Text(
        label,
        style: const TextStyle(color: Colors.white60, fontSize: 12),
      ),
    );
  }
}

/// Abre el [VoiceSheet] y ejecuta [onCmd] cuando hay un resultado.
/// Devuelve un [Future] que se completa cuando el panel se cierra.
Future<void> showVoiceSheet(
    BuildContext context, void Function(VoiceCmd) onCmd) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => VoiceSheet(onCmd: onCmd),
  );
}
