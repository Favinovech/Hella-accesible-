import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'beacon_service.dart';
import 'core.dart';
import 'models.dart';
import 'voice.dart';

// ----------------- helpers de tema (se adaptan a alto contraste) -----------------
Color _surface(BuildContext c) => Theme.of(c).colorScheme.surface;
Color _border(BuildContext c) => Theme.of(c).dividerColor;
Color _muted(BuildContext c) => Theme.of(c).colorScheme.onSurface.withValues(alpha: 0.6);

// =============================================================================
//  LECTOR AUTOMÁTICO DE PANTALLA — "modo lectura" usa la voz nativa de
//  Android (a través de TtsService/flutter_tts) para anunciar, sin que el
//  usuario tenga que tocar nada, qué pantalla es y qué funciones/botones
//  tiene disponibles, incluyendo los comandos de voz que puede usar ahí.
// =============================================================================

/// Anuncia [text] en voz alta si el modo lectura está activo.
void announce(BuildContext context, String text) {
  final settings = AppStateScope.of(context);
  if (!settings.readingMode) return;
  TtsService.instance.speak(text, speed: settings.voiceSpeed);
}

/// Envuelve una pantalla sin estado para que anuncie su contenido por voz
/// una sola vez, justo después de construirse (cuando Navigator la empuja).
class ScreenAnnouncer extends StatefulWidget {
  final String text;
  final Widget child;
  const ScreenAnnouncer({super.key, required this.text, required this.child});
  @override
  State<ScreenAnnouncer> createState() => _ScreenAnnouncerState();
}

class _ScreenAnnouncerState extends State<ScreenAnnouncer> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance
        .addPostFrameCallback((_) => mounted ? announce(context, widget.text) : null);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

// =============================================================================
//  WIDGETS COMPARTIDOS
// =============================================================================

class HuellaLogo extends StatelessWidget {
  final double fontSize;
  const HuellaLogo({super.key, this.fontSize = 18});
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.graphic_eq, color: AppColors.yellowDark, size: 22),
        const SizedBox(width: 8),
        Text('Huella Sonora',
            style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w800)),
      ],
    );
  }
}

void showSosDialog(BuildContext context) => showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Asistencia SOS'),
        content: const Text(
            'Se contactará con el personal de apoyo del sitio. Mantén la calma, quédate donde estás.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Entendido')),
        ],
      ),
    );

class SosButton extends StatelessWidget {
  const SosButton({super.key});
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Botón de emergencia SOS. Solicita asistencia inmediata.',
      child: Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Material(
          color: AppColors.sos,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => showSosDialog(context),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Text('SOS',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 13)),
            ),
          ),
        ),
      ),
    );
  }
}

/// Botón grande amarillo (CTA principal). Altura mínima accesible.
class PrimaryButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback onTap;
  const PrimaryButton(
      {super.key, required this.label, this.icon, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: AppColors.yellow,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, color: AppColors.ink),
                  const SizedBox(width: 10),
                ],
                Flexible(
                  child: Text(label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w700,
                          fontSize: 16)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Botón con gradiente morado (acción de recorrido).
class GradientButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  const GradientButton(
      {super.key,
      required this.label,
      required this.icon,
      required this.onTap});
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
                colors: [AppColors.purpleA, AppColors.purpleB]),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white),
              const SizedBox(width: 10),
              Text(label,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 16)),
            ],
          ),
        ),
      ),
    );
  }
}

class SectionLabel extends StatelessWidget {
  final String text;
  const SectionLabel(this.text, {super.key});
  @override
  Widget build(BuildContext context) {
    return Text(text.toUpperCase(),
        style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
            color: _muted(context)));
  }
}

/// Foto del lugar (assets/images/...) si existe; si no, el color + ícono de
/// respaldo. `errorBuilder` cubre el caso de que el asset aún no se haya
/// agregado al proyecto (no falla, solo muestra el respaldo).
class _PlaceImage extends StatelessWidget {
  final Place place;
  final double? width;
  final double? height;
  final double iconSize;
  const _PlaceImage({
    required this.place,
    this.width,
    this.height,
    this.iconSize = 28,
  });

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: width,
      height: height,
      color: place.tint,
      alignment: Alignment.center,
      child: Icon(place.icon, color: Colors.white70, size: iconSize),
    );
    if (place.imageAsset == null) return fallback;
    return Image.asset(
      'assets/${place.imageAsset!}',
      width: width,
      height: height,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => fallback,
    );
  }
}

class PlaceCard extends StatelessWidget {
  final Place place;
  final VoidCallback onTap;
  const PlaceCard({super.key, required this.place, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${place.name}. ${place.region}',
      child: Material(
        color: _surface(context),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _border(context)),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: _PlaceImage(
                      place: place, width: 52, height: 52, iconSize: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(place.name,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 15)),
                      const SizedBox(height: 2),
                      Text(place.region,
                          style: TextStyle(
                              fontSize: 12.5, color: _muted(context))),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: _muted(context)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Campo de búsqueda con micrófono (orientado a comando de voz).
class SearchField extends StatelessWidget {
  final String hint;
  final void Function(VoiceCmd)? onVoiceCmd;
  const SearchField({super.key, required this.hint, this.onVoiceCmd});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _surface(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border(context)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          Icon(Icons.search, color: _muted(context), size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              decoration: InputDecoration(
                hintText: hint,
                border: InputBorder.none,
                isCollapsed: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          Semantics(
            button: true,
            label: 'Buscar por voz',
            child: IconButton(
              icon: const Icon(Icons.mic, color: AppColors.yellowDark),
              onPressed: () {
                if (onVoiceCmd != null) {
                  showVoiceSheet(context, onVoiceCmd!);
                } else {
                  _listeningDemo(context);
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}

void _listeningDemo(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
    content: Text('Escuchando… (demo de comando por voz)'),
    duration: Duration(seconds: 2),
  ));
}

// ---- Estado global reactivo de rutas guardadas (demo, sin persistencia) ----
final _savedNotifier = ValueNotifier<Set<String>>({
  'Machu Picchu',
  'Sacsayhuamán',
  'MALI · Museo de Arte de Lima',
});

void _toggleSave(Place place) {
  final next = Set<String>.from(_savedNotifier.value);
  if (next.contains(place.name)) {
    next.remove(place.name);
  } else {
    next.add(place.name);
  }
  _savedNotifier.value = next;
}

// Callback para cambiar pestaña desde comandos de voz (lo establece HomeShell)
void Function(int)? _voiceTabNavigate;

/// Pila de manejadores de voz de la pantalla actualmente visible (lugar o
/// recorrido). Permite que comandos globales —el botón físico de volumen o
/// el micrófono del shell— lleguen a la pantalla correcta (p. ej. "iniciar
/// recorrido" estando en el detalle de un lugar) en lugar de caer siempre
/// en el manejador genérico, que no sabe qué lugar está abierto.
final List<void Function(VoiceCmd)> _voiceHandlerStack = [];

void pushVoiceHandler(void Function(VoiceCmd) handler) =>
    _voiceHandlerStack.add(handler);

void popVoiceHandler(void Function(VoiceCmd) handler) {
  if (_voiceHandlerStack.isNotEmpty && _voiceHandlerStack.last == handler) {
    _voiceHandlerStack.removeLast();
  } else {
    _voiceHandlerStack.remove(handler);
  }
}

/// Anuncia por voz (síntesis de Android) un mensaje de error/alerta o
/// confirmación, para que el usuario sepa si su comando funcionó o no.
void announceFeedback(BuildContext context, String text) {
  if (text.isEmpty) return;
  final settings = AppStateScope.of(context);
  TtsService.instance.speak(text, speed: settings.voiceSpeed);
}

void _showFeedback(BuildContext context, String text,
    {Duration duration = const Duration(seconds: 2)}) {
  announceFeedback(context, text);
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(text), duration: duration));
}

/// Procesa un [VoiceCmd] y ejecuta la acción de navegación correspondiente.
void _handleVoiceCmd(BuildContext context, VoiceCmd cmd) {
  switch (cmd) {
    case VoiceCmdOpenPlace(:final place):
      Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => PlaceDetailScreen(place: place)));
    case VoiceCmdOpenCategory(:final cat):
      if (cat == 'museos') {
        Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => CategoryListScreen(
                    title: 'Museos del Perú', places: museos)));
      } else {
        Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => CategoryListScreen(
                    title: 'Centros Arqueológicos',
                    places: centrosArqueologicos)));
      }
    case VoiceCmdGoTab(:final index):
      _voiceTabNavigate?.call(index);
    case VoiceCmdSavedRoutes():
      Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => const RutasGuardadasScreen()));
    case VoiceCmdTour(:final action):
      _showFeedback(
          context, 'Comando "$action" disponible durante el recorrido');
    case VoiceCmdSos():
      showSosDialog(context);
    case VoiceCmdDownload():
    case VoiceCmdStartTour():
    case VoiceCmdSave():
      _showFeedback(context, 'Abre un lugar primero para usar ese comando');
    case VoiceCmdUnknown(:final text):
      _showFeedback(
          context,
          text.isEmpty
              ? 'No se entendió. Intenta de nuevo.'
              : 'No entendí "$text". Prueba con el nombre de un lugar.');
  }
}

/// Acceso público para abrir el panel de comandos por voz desde fuera de
/// este archivo (p. ej. al pulsar el botón físico de bajar volumen). Si hay
/// una pantalla (lugar/recorrido) que registró su propio manejador, los
/// comandos se entregan ahí primero.
Future<void> openGlobalVoiceSheet(BuildContext context) {
  final activeHandler =
      _voiceHandlerStack.isEmpty ? null : _voiceHandlerStack.last;
  return showVoiceSheet(
      context, activeHandler ?? (cmd) => _handleVoiceCmd(context, cmd));
}

// =============================================================================
//  LOGIN
// =============================================================================

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _listening = false;

  @override
  void initState() {
    super.initState();
    // Registra este handler para que el doble-pulsación del botón de volumen
    // también pueda ejecutar "continuar" desde la pantalla de login.
    pushVoiceHandler(_handleLoginVoiceCmd);
    WidgetsBinding.instance.addPostFrameCallback((_) => _announceAndListen());
  }

  @override
  void dispose() {
    popVoiceHandler(_handleLoginVoiceCmd);
    super.dispose();
  }

  /// Recibe comandos de voz desde el VoiceSheet (abierto con doble botón de
  /// volumen). "continuar" se parsea como VoiceCmdTour('play') porque es
  /// también un comando de recorrido — aquí lo redirigimos al login.
  void _handleLoginVoiceCmd(VoiceCmd cmd) {
    if (!mounted) return;
    if (cmd is VoiceCmdTour && cmd.action == 'play') {
      setState(() => _listening = false);
      _continue();
    } else if (cmd is VoiceCmdUnknown && cmd.text.isNotEmpty) {
      final t = stripAccents(cmd.text.toLowerCase());
      if (RegExp(r'\bcontinuar\b|\bentrar\b|\biniciar sesion\b|\blogin\b|\bgoogle\b')
          .hasMatch(t)) {
        setState(() => _listening = false);
        _continue();
      } else {
        final settings = AppStateScope.of(context);
        TtsService.instance.speak('Di "continuar" para entrar.',
            speed: settings.voiceSpeed);
      }
    }
  }

  void _continue() {
    // TODO: integrar google_sign_in aquí.
    VoiceService.instance.cancel();
    Navigator.of(context)
        .pushReplacement(MaterialPageRoute(builder: (_) => const HomeShell()));
  }

  Future<void> _announceAndListen() async {
    if (!mounted) return;
    final settings = AppStateScope.of(context);
    if (settings.readingMode) {
      await TtsService.instance.speak(
        'Bienvenido a Huella Sonora. Toca el botón, o di "continuar", '
        'para entrar con Google.',
        speed: settings.voiceSpeed,
      );
    }
    if (mounted && settings.voiceCommands) await _listenForContinue();
  }

  Future<void> _listenForContinue() async {
    if (!mounted) return;
    setState(() => _listening = true);
    await VoiceService.instance.listen(onResult: (words, isFinal) {
      if (!mounted || !isFinal) return;
      setState(() => _listening = false);
      final t = stripAccents(words.toLowerCase());
      if (RegExp(r'\bcontinuar\b|\bentrar\b|\biniciar sesion\b|\blogin\b|\bgoogle\b')
          .hasMatch(t)) {
        _continue();
      } else if (words.isNotEmpty) {
        final settings = AppStateScope.of(context);
        TtsService.instance.speak('No entendí. Toca el botón para continuar.',
            speed: settings.voiceSpeed);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.graphic_eq, size: 44, color: AppColors.ink),
                const SizedBox(height: 14),
                const Text('HUELLA SONORA',
                    style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1)),
                const SizedBox(height: 8),
                const Text('Bienvenido a Huella Sonora',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text('Accesibilidad acústica para un mundo sin barreras visuales.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _muted(context), fontSize: 13)),
                const SizedBox(height: 28),
                // círculo con onda de audio
                Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    color: AppColors.ink,
                    shape: BoxShape.circle,
                    border: Border.all(
                        color:
                            _listening ? AppColors.purpleA : AppColors.yellow,
                        width: 3),
                  ),
                  child: const Center(
                    child: SizedBox(
                      width: 96,
                      height: 56,
                      child: CustomPaint(painter: _WaveformPainter()),
                    ),
                  ),
                ),
                if (_listening)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text('Escuchando… di "continuar"',
                        style: TextStyle(
                            color: AppColors.purpleA,
                            fontWeight: FontWeight.w600,
                            fontSize: 13)),
                  ),
                const SizedBox(height: 32),
                PrimaryButton(
                  label: 'Continuar con Google',
                  icon: Icons.login,
                  onTap: _continue,
                ),
                const SizedBox(height: 12),
                Text(
                  'Al continuar, aceptas nuestros términos de servicio y política de accesibilidad.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: _muted(context)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WaveformPainter extends CustomPainter {
  const _WaveformPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final heights = [0.25, 0.5, 0.85, 0.45, 1.0, 0.6, 0.9, 0.35, 0.7, 0.3];
    final barW = size.width / (heights.length * 1.6);
    final paint = Paint()
      ..color = AppColors.yellow
      ..strokeCap = StrokeCap.round
      ..strokeWidth = barW;
    for (int i = 0; i < heights.length; i++) {
      final x = (i * 1.6 + 0.5) * barW;
      final h = heights[i] * size.height;
      canvas.drawLine(Offset(x, (size.height - h) / 2),
          Offset(x, (size.height + h) / 2), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// =============================================================================
//  SHELL CON NAVEGACIÓN INFERIOR
// =============================================================================

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  final _pages = const [InicioScreen(), PerfilScreen(), AjustesScreen()];

  static const _tabAnnouncements = [
    'Inicio. Busca un lugar para visitar, di el nombre de un lugar, '
        '"museos", "arqueológicos", "guardadas", "perfil" o "ajustes".',
    'Perfil. Funciones disponibles: editar perfil, ver rutas guardadas, y '
        'cerrar sesión.',
    'Ajustes de accesibilidad. Puedes activar o desactivar modo offline, '
        'modo lectura, alto contraste y comandos de voz, además de ajustar '
        'el tamaño de letra y la velocidad de la voz.',
  ];

  void _setIndex(int i) {
    setState(() => _index = i);
    announce(context, _tabAnnouncements[i]);
  }

  @override
  void initState() {
    super.initState();
    _voiceTabNavigate = _setIndex;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) announce(context, _tabAnnouncements[_index]);
    });
  }

  @override
  void dispose() {
    _voiceTabNavigate = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = AppStateScope.of(context);
    return Scaffold(
      body: SafeArea(child: IndexedStack(index: _index, children: _pages)),
      floatingActionButton: settings.voiceCommands
          ? Semantics(
              button: true,
              label: 'Comando por voz. Accede a cualquier función hablando.',
              child: FloatingActionButton(
                backgroundColor: AppColors.yellow,
                foregroundColor: AppColors.ink,
                onPressed: () => openGlobalVoiceSheet(context),
                child: const Icon(Icons.mic),
              ),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _setIndex,
        backgroundColor: _surface(context),
        indicatorColor: AppColors.yellow.withValues(alpha: 0.35),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Inicio'),
          NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Perfil'),
          NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings),
              label: 'Ajustes'),
        ],
      ),
    );
  }
}

// =============================================================================
//  INICIO
// =============================================================================

class InicioScreen extends StatelessWidget {
  const InicioScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 8, 8, 0),
          child: Row(
            children: [
              HuellaLogo(),
              Spacer(),
              SosButton(),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            children: [
              const Text('¿A dónde quieres ir?',
                  style:
                      TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              SearchField(
                hint: 'Buscar dirección o lugar…',
                onVoiceCmd: (cmd) => _handleVoiceCmd(context, cmd),
              ),
              const SizedBox(height: 24),
              Center(
                child: Semantics(
                  button: true,
                  label: 'Buscar por voz. Toca y di a dónde quieres ir.',
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => showVoiceSheet(
                        context, (cmd) => _handleVoiceCmd(context, cmd)),
                    child: Container(
                      width: 132,
                      height: 132,
                      decoration: const BoxDecoration(
                          color: AppColors.yellow, shape: BoxShape.circle),
                      child: const Icon(Icons.mic,
                          size: 52, color: AppColors.ink),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 28),
              const SectionLabel('Categorías'),
              const SizedBox(height: 10),
              _CategoryTile(
                icon: Icons.account_balance,
                label: 'Centros Arqueológicos',
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => CategoryListScreen(
                            title: 'Centros Arqueológicos',
                            places: centrosArqueologicos))),
              ),
              const SizedBox(height: 10),
              _CategoryTile(
                icon: Icons.museum,
                label: 'Museos del Perú',
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => CategoryListScreen(
                            title: 'Museos del Perú', places: museos))),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CategoryTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _CategoryTile(
      {required this.icon, required this.label, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: _surface(context),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 60),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _border(context)),
            ),
            child: Row(
              children: [
                Icon(icon, color: AppColors.yellowDark),
                const SizedBox(width: 12),
                Expanded(
                    child: Text(label,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 15))),
                Icon(Icons.arrow_forward, color: _muted(context)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// =============================================================================
//  LISTA POR CATEGORÍA
// =============================================================================

class CategoryListScreen extends StatelessWidget {
  final String title;
  final List<Place> places;
  const CategoryListScreen(
      {super.key, required this.title, required this.places});

  @override
  Widget build(BuildContext context) {
    final destacado = places.first;
    final resto = places.skip(1).toList();
    return ScreenAnnouncer(
      text: '$title. Destacado: ${destacado.name}. '
          'Di el nombre de un lugar para abrirlo, o usa el micrófono.',
      child: Scaffold(
        appBar: AppBar(title: Text(title)),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            SearchField(
              hint: 'Buscar ${title.split(' ').first.toLowerCase()}…',
              onVoiceCmd: (cmd) => _handleVoiceCmd(context, cmd),
            ),
            const SizedBox(height: 18),
            const SectionLabel('Destacado'),
            const SizedBox(height: 10),
            _FeaturedCard(place: destacado),
            const SizedBox(height: 18),
            const SectionLabel('Explorar por región'),
            const SizedBox(height: 10),
            ...resto.map((p) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: PlaceCard(
                      place: p,
                      onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => PlaceDetailScreen(place: p)))),
                )),
          ],
        ),
      ),
    );
  }
}

class _FeaturedCard extends StatelessWidget {
  final Place place;
  const _FeaturedCard({required this.place});
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Destacado: ${place.name}. ${place.region}',
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => PlaceDetailScreen(place: place))),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 150,
            child: Stack(
              fit: StackFit.expand,
              children: [
                _PlaceImage(place: place, iconSize: 48),
                // Degradado oscuro para que el texto blanco se lea sobre la foto.
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Colors.black54],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (place.worldHeritage)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                              color: AppColors.yellow,
                              borderRadius: BorderRadius.circular(6)),
                          child: const Text('Patrimonio de la Humanidad',
                              style: TextStyle(
                                  color: AppColors.ink,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700)),
                        ),
                      const Spacer(),
                      Text(place.name,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800)),
                      Text(place.region,
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// =============================================================================
//  DETALLE DEL LUGAR
// =============================================================================

class PlaceDetailScreen extends StatefulWidget {
  final Place place;
  const PlaceDetailScreen({super.key, required this.place});
  @override
  State<PlaceDetailScreen> createState() => _PlaceDetailScreenState();
}

class _PlaceDetailScreenState extends State<PlaceDetailScreen> {
  bool _downloading = false;
  bool _downloaded = false;

  @override
  void initState() {
    super.initState();
    pushVoiceHandler(_handlePlaceVoiceCmd);
    final p = widget.place;
    final hasTour = p.stations.isNotEmpty;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      announce(
        context,
        '${p.name}. ${p.subtitle}. Funciones disponibles: descargar audios, '
        '${hasTour ? "iniciar recorrido, " : ""}guardar ruta, y el botón SOS '
        'de emergencia. Usa el micrófono, o pulsa dos veces el botón de '
        'bajar volumen, para activarlas por voz.',
      );
    });
  }

  @override
  void dispose() {
    popVoiceHandler(_handlePlaceVoiceCmd);
    super.dispose();
  }

  Future<void> _download() async {
    setState(() => _downloading = true);
    // TODO: descarga real de audios para uso offline.
    await Future.delayed(const Duration(milliseconds: 1400));
    if (mounted) {
      setState(() {
        _downloading = false;
        _downloaded = true;
      });
    }
  }

  void _toggleSaveCurrent() {
    final p = widget.place;
    _toggleSave(p);
    final nowSaved = _savedNotifier.value.contains(p.name);
    _showFeedback(context,
        nowSaved ? 'Ruta guardada' : 'Ruta eliminada de guardados',
        duration: const Duration(seconds: 1));
  }

  void _handlePlaceVoiceCmd(VoiceCmd cmd) {
    switch (cmd) {
      case VoiceCmdDownload():
        if (_downloaded) {
          _showFeedback(context, 'Los audios ya están descargados');
        } else if (!_downloading) {
          announceFeedback(context, 'Descargando audios');
          _download();
        }
      case VoiceCmdStartTour():
        if (widget.place.stations.isNotEmpty) {
          Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => RecorridoScreen(place: widget.place)));
        } else {
          _showFeedback(context, 'Este lugar no tiene recorrido disponible');
        }
      case VoiceCmdSave():
        _toggleSaveCurrent();
      case VoiceCmdSos():
        showSosDialog(context);
      default:
        _handleVoiceCmd(context, cmd);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.place;
    final hasTour = p.stations.isNotEmpty;
    final settings = AppStateScope.of(context);
    return Scaffold(
      floatingActionButton: settings.voiceCommands
          ? Semantics(
              button: true,
              label: 'Comando por voz para este lugar',
              child: FloatingActionButton(
                backgroundColor: AppColors.purpleA,
                foregroundColor: Colors.white,
                onPressed: () =>
                    showVoiceSheet(context, _handlePlaceVoiceCmd),
                child: const Icon(Icons.mic),
              ),
            )
          : null,
      appBar: AppBar(
        title: Text(p.name),
        actions: [
          ValueListenableBuilder<Set<String>>(
            valueListenable: _savedNotifier,
            builder: (_, saved, __) => IconButton(
              icon: Icon(
                saved.contains(p.name)
                    ? Icons.bookmark
                    : Icons.bookmark_border,
                color: saved.contains(p.name) ? AppColors.sos : null,
              ),
              tooltip: saved.contains(p.name)
                  ? 'Quitar de guardados'
                  : 'Guardar ruta',
              onPressed: () {
                _toggleSave(p);
                final nowSaved = _savedNotifier.value.contains(p.name);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(nowSaved
                      ? 'Ruta guardada'
                      : 'Ruta eliminada de guardados'),
                  duration: const Duration(seconds: 1),
                ));
              },
            ),
          ),
          const SosButton(),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: _PlaceImage(
                place: p, width: double.infinity, height: 180, iconSize: 64),
          ),
          const SizedBox(height: 14),
          Row(children: [
            if (p.worldHeritage)
              const _Tag(text: 'Patrimonio de la Humanidad', color: AppColors.yellow),
            if (p.worldHeritage) const SizedBox(width: 8),
            _Tag(text: p.region.split('·').first.trim(), color: _border(context)),
          ]),
          const SizedBox(height: 12),
          Text(p.subtitle,
              style:
                  const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 16),
          _InfoRow(icon: Icons.place, label: 'Ubicación', value: p.location),
          const SizedBox(height: 10),
          _InfoRow(icon: Icons.account_balance, label: 'Tipo', value: p.typeLabel),
          const SizedBox(height: 24),
          PrimaryButton(
            label: _downloaded
                ? 'Audios descargados ✓'
                : (_downloading ? 'Descargando…' : 'Descargar audios'),
            icon: _downloaded ? Icons.check_circle : Icons.download,
            onTap: _downloading || _downloaded ? () {} : _download,
          ),
          const SizedBox(height: 12),
          if (hasTour)
            GradientButton(
              label: 'Iniciar Recorrido',
              icon: Icons.play_arrow,
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => RecorridoScreen(place: p))),
            ),
          const SizedBox(height: 10),
          Center(
            child: Text('Disponible para uso sin conexión',
                style: TextStyle(fontSize: 12, color: _muted(context))),
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String text;
  final Color color;
  const _Tag({required this.text, required this.color});
  @override
  Widget build(BuildContext context) {
    final onYellow = color == AppColors.yellow;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration:
          BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
      child: Text(text,
          style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: onYellow ? AppColors.ink : null)),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoRow(
      {required this.icon, required this.label, required this.value});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _surface(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border(context)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: _muted(context)),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: TextStyle(fontSize: 12, color: _muted(context))),
              Text(value,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w600)),
            ],
          ),
        ],
      ),
    );
  }
}

// =============================================================================
//  RECORRIDO (núcleo de la experiencia)
// =============================================================================

class RecorridoScreen extends StatefulWidget {
  final Place place;
  const RecorridoScreen({super.key, required this.place});
  @override
  State<RecorridoScreen> createState() => _RecorridoScreenState();
}

class _RecorridoScreenState extends State<RecorridoScreen> {
  int _index = 0;
  bool _playing = false;

  // ── AudioPlayer real ──────────────────────────────────────────────────────
  final _player = AudioPlayer();
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  final List<StreamSubscription<dynamic>> _subs = [];

  // ── Simulación (fallback cuando la estación no tiene audioAsset) ──────────
  Timer? _simTimer;
  double _simProgress = 0.0;

  // ── BLE Beacons ──────────────────────────────────────────────────────────
  late final BeaconService _beaconService;
  bool _bleAvailable = true;

  List<Station> get _stations => widget.place.stations;
  Station get _station => _stations[_index];
  bool get _hasAudio => _station.audioAsset != null;

  /// Progreso 0..1 de la narración actual (real o simulada).
  double get _progress {
    if (_hasAudio) {
      final ms = _duration.inMilliseconds;
      return ms == 0 ? 0 : (_position.inMilliseconds / ms).clamp(0.0, 1.0);
    }
    return _simProgress;
  }

  @override
  void initState() {
    super.initState();
    _subs.addAll([
      _player.onPlayerStateChanged.listen((s) {
        if (mounted) setState(() => _playing = s == PlayerState.playing);
      }),
      _player.onPositionChanged.listen((pos) {
        if (mounted) setState(() => _position = pos);
      }),
      _player.onDurationChanged.listen((dur) {
        if (mounted) setState(() => _duration = dur);
      }),
      _player.onPlayerComplete.listen((_) {
        if (!mounted) return;
        setState(() { _playing = false; _position = Duration.zero; });
        // Avanzar automáticamente a la siguiente estación
        if (_index < _stations.length - 1) {
          Future.delayed(const Duration(milliseconds: 600), () {
            if (mounted) _go(1);
          });
        }
      }),
    ]);

    // ── Inicializar servicio BLE ──────────────────────────────────────────
    _beaconService = BeaconService();

    // Disparo automático: baliza entra en INMEDIATO → ir a esa estación
    _beaconService.onTriggered = (int minor) {
      final targetIndex = minor - 1; // minor es 1-indexed
      if (!mounted) return;
      if (targetIndex < 0 || targetIndex >= _stations.length) return;
      if (targetIndex == _index && _playing) return; // ya está reproduciéndose
      _go(targetIndex - _index);
      Future.microtask(() {
        if (mounted && !_playing) _togglePlay();
      });
    };

    // Orientación: baliza pasa de LEJOS a CERCA
    _beaconService.onApproach = (int minor) {
      final targetIndex = minor - 1;
      if (!mounted) return;
      if (targetIndex < 0 || targetIndex >= _stations.length) return;
      final hint = _stations[targetIndex].hint;
      debugPrint('[Recorrido] Aproximándose a estación ${targetIndex + 1}: $hint');
    };

    _startBLE();
    pushVoiceHandler(_handleTourVoiceCmd);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _announceStation(intro: true);
    });
  }

  /// Anuncia por voz la estación actual y los comandos disponibles, para que
  /// el modo lectura funcione como un lector de pantalla automático.
  void _announceStation({bool intro = false}) {
    final total = _stations.length;
    final prefix = intro ? 'Recorrido de ${widget.place.name}. ' : '';
    announce(
      context,
      '$prefix Estación ${_index + 1} de $total. ${_station.hint} '
      'Di reproducir, siguiente, anterior, repetir o pausa.',
    );
  }

  @override
  void dispose() {
    popVoiceHandler(_handleTourVoiceCmd);
    _simTimer?.cancel();
    TtsService.instance.stop();
    for (final s in _subs) {
      s.cancel();
    }
    _player.dispose();
    _beaconService.dispose();
    super.dispose();
  }

  Future<void> _togglePlay() async {
    // Silencia cualquier anuncio del lector automático (intro de la estación,
    // confirmaciones, etc.) para que no se cruce con el audio del recorrido.
    await TtsService.instance.stop();
    if (_hasAudio) {
      if (_playing) {
        await _player.pause();
      } else if (_position > Duration.zero) {
        await _player.resume();
      } else {
        await _startAudio();
      }
    } else {
      _toggleSim();
    }
  }

  Future<void> _startAudio() async {
    final asset = _station.audioAsset!;
    debugPrint('[Audio] Intentando reproducir asset: "$asset"');
    try {
      // Forzar altavoz (speaker) en lugar del auricular de llamadas
      await _player.setAudioContext(AudioContext(
        android: const AudioContextAndroid(
          isSpeakerphoneOn: true,
          stayAwake: false,
          contentType: AndroidContentType.speech,
          usageType: AndroidUsageType.media,
          audioFocus: AndroidAudioFocus.gain,
        ),
      ));
      await _player.play(AssetSource(asset));
      debugPrint('[Audio] ✅ Reproduciendo "$asset"');
    } catch (e, st) {
      debugPrint('[Audio] ❌ Error reproduciendo "$asset": $e\n$st');
      if (!mounted) return;
      _showFeedback(context, 'Audio no disponible: $e',
          duration: const Duration(seconds: 5));
      _toggleSim();
    }
  }

  /// Lee la narración en voz alta (lector real) cuando la estación no tiene
  /// audio grabado. La barra de progreso se anima con una duración estimada
  /// a partir del número de palabras, y se cierra cuando el lector termina.
  void _toggleSim() {
    if (_playing) {
      _simTimer?.cancel();
      TtsService.instance.stop();
      setState(() => _playing = false);
      return;
    }
    final speed = AppStateScope.of(context).voiceSpeed;
    final wordCount =
        _station.narration.trim().split(RegExp(r'\s+')).length;
    final estimatedMs =
        ((wordCount / (2.3 * speed)) * 1000).clamp(3000, 120000).toDouble();
    setState(() {
      _playing = true;
      _simProgress = 0;
    });
    const stepMs = 120;
    _simTimer = Timer.periodic(const Duration(milliseconds: stepMs), (t) {
      if (!mounted) { t.cancel(); return; }
      setState(() {
        _simProgress = (_simProgress + stepMs / estimatedMs).clamp(0.0, 0.98);
      });
    });
    TtsService.instance.speak(
      _station.narration,
      speed: speed,
      onDone: () {
        if (!mounted) return;
        _simTimer?.cancel();
        setState(() {
          _simProgress = 1;
          _playing = false;
        });
        if (_index < _stations.length - 1) {
          Future.delayed(const Duration(milliseconds: 600), () {
            if (mounted) _go(1);
          });
        }
      },
    );
  }

  void _go(int delta) {
    final next = _index + delta;
    if (next < 0 || next >= _stations.length) return;
    _simTimer?.cancel();
    TtsService.instance.stop();
    _player.stop();
    setState(() {
      _index = next;
      _position = Duration.zero;
      _duration = Duration.zero;
      _playing = false;
      _simProgress = 0;
    });
    _announceStation();
  }

  Future<void> _startBLE() async {
    try {
      await _beaconService.start();
    } catch (e) {
      debugPrint('[Recorrido] BLE no disponible: $e');
      if (mounted) setState(() => _bleAvailable = false);
    }
  }

  Future<void> _repeat() async {
    _simTimer?.cancel();
    await TtsService.instance.stop();
    await _player.stop();
    setState(() {
      _position = Duration.zero;
      _simProgress = 0;
      _playing = false;
    });
    _beaconService.allowReplay(_index + 1);
    await _togglePlay();
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _handleTourVoiceCmd(VoiceCmd cmd) {
    switch (cmd) {
      case VoiceCmdTour(:final action):
        switch (action) {
          case 'siguiente':
            _go(1);
          case 'anterior':
            _go(-1);
          case 'repetir':
            _repeat();
          case 'pausa':
            if (_playing) _togglePlay();
          case 'play':
            if (!_playing) _togglePlay();
        }
      case VoiceCmdSos():
        showSosDialog(context);
      default:
        if (mounted) _showFeedback(context, _commandLabel(cmd));
    }
  }

  String _commandLabel(VoiceCmd cmd) => switch (cmd) {
        VoiceCmdOpenPlace(:final place) =>
          'Para ir a ${place.name}, termina el recorrido primero.',
        VoiceCmdOpenCategory() => 'Termina el recorrido para ir a categorías.',
        VoiceCmdGoTab() => 'Termina el recorrido para cambiar de pantalla.',
        VoiceCmdSavedRoutes() => 'Termina el recorrido para ver guardados.',
        VoiceCmdDownload() => 'Termina el recorrido para descargar audios.',
        VoiceCmdStartTour() => 'Ya estás en un recorrido.',
        VoiceCmdSave() => 'Termina el recorrido para guardar la ruta.',
        VoiceCmdSos() => '',
        VoiceCmdTour() => '',
        VoiceCmdUnknown(:final text) =>
          'No entendí "${text.isEmpty ? '…' : text}".',
      };

  @override
  Widget build(BuildContext context) {
    final settings = AppStateScope.of(context);
    final total = _stations.length;
    final overall = (_index + _progress) / total;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.place.name),
        actions: const [SosButton()],
      ),
      floatingActionButton: settings.voiceCommands
          ? Semantics(
              button: true,
              label: 'Comando por voz para el recorrido',
              child: FloatingActionButton(
                backgroundColor: AppColors.purpleA,
                foregroundColor: Colors.white,
                onPressed: () =>
                    showVoiceSheet(context, _handleTourVoiceCmd),
                child: const Icon(Icons.mic),
              ),
            )
          : null,
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        // Doble toque alterna pausa/reanudar, igual que el botón central.
        onDoubleTap: _togglePlay,
        child: Stack(
        children: [
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Column(
                children: [
                  Row(
                    children: [
                      Text('Estación ${_index + 1} de $total',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      const Spacer(),
                      Text('${(overall * 100).round()}% recorrido',
                          style: TextStyle(color: _muted(context), fontSize: 12)),
                    ],
                  ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: overall,
                  minHeight: 8,
                  backgroundColor: _border(context),
                  color: AppColors.purpleA,
                ),
              ),
              // Tiempo mm:ss — visible solo cuando hay audio real cargado
              if (_hasAudio && _duration.inSeconds > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(_fmt(_position),
                          style: TextStyle(
                              fontSize: 11, color: _muted(context))),
                      Text(_fmt(_duration),
                          style: TextStyle(
                              fontSize: 11, color: _muted(context))),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              // foto del lugar con ícono de señal/baliza superpuesto
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  height: 150,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _PlaceImage(place: widget.place, iconSize: 48),
                      Center(
                        child: Container(
                          width: 54,
                          height: 54,
                          decoration: const BoxDecoration(
                              color: Colors.black26, shape: BoxShape.circle),
                          child: const Icon(Icons.sensors,
                              color: Colors.white, size: 28),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // contenido desplazable de la estación
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_station.hint,
                          style: TextStyle(
                              fontSize: 15,
                              color: _muted(context),
                              height: 1.35)),
                      const SizedBox(height: 14),
                      // narración resaltada (modo lectura)
                      if (settings.readingMode)
                        Semantics(
                          label: 'Narración: ${_station.narration}',
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.highlight,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(_station.narration,
                                style: const TextStyle(
                                    fontSize: 18,
                                    height: 1.4,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.ink)),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _repeat,
                      icon: const Icon(Icons.replay, size: 18),
                      label: const Text('Repetir'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.purpleA,
                        side: const BorderSide(color: AppColors.purpleA),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _listeningDemo(context),
                      icon: const Icon(Icons.campaign, size: 18),
                      label: const Text('Narración externa'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.purpleA,
                        side: const BorderSide(color: AppColors.purpleA),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  IconButton(
                    iconSize: 34,
                    onPressed: _index > 0 ? () => _go(-1) : null,
                    icon: const Icon(Icons.skip_previous),
                    tooltip: 'Estación anterior',
                  ),
                  Semantics(
                    button: true,
                    label: _playing ? 'Pausar narración' : 'Reproducir narración',
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _togglePlay,
                      child: Container(
                        width: 68,
                        height: 68,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                              colors: [AppColors.purpleA, AppColors.purpleB]),
                        ),
                        child: Icon(_playing ? Icons.pause : Icons.play_arrow,
                            color: Colors.white, size: 34),
                      ),
                    ),
                  ),
                  IconButton(
                    iconSize: 34,
                    onPressed:
                        _index < total - 1 ? () => _go(1) : null,
                    icon: const Icon(Icons.skip_next),
                    tooltip: 'Siguiente estación',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),          // cierra SafeArea (primer hijo del Stack)

      // ── Overlay BLE de debug (solo en modo debug) ─────────────────────────
      if (kDebugMode)
        Positioned(
          bottom: 90,
          left: 12,
          right: 12,
          child: AnimatedBuilder(
            animation: _beaconService,
            builder: (_, __) {
              if (!_bleAvailable) {
                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'BLE no disponible (emulador o sin permisos)',
                    style: TextStyle(color: Colors.orange, fontSize: 11),
                  ),
                );
              }
              final bs = _beaconService.beacons;
              if (bs.isEmpty) {
                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'BLE: sin balizas detectadas',
                    style: TextStyle(color: Colors.white54, fontSize: 11),
                  ),
                );
              }
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: bs.values.map((b) {
                    final color = switch (b.zone) {
                      ProximityZone.inmediato => Colors.greenAccent,
                      ProximityZone.cerca => Colors.yellowAccent,
                      ProximityZone.lejos => Colors.redAccent,
                    };
                    return Text(
                      'S${b.minor}: ${b.rssiSmoothed} dBm  ${b.zone.label}'
                      '${b.played ? "  ✓" : ""}',
                      style: TextStyle(
                          color: color,
                          fontSize: 11,
                          fontFamily: 'monospace'),
                    );
                  }).toList(),
                ),
              );
            },
          ),
        ),

      // ── Botón oculto para simular baliza sin ESP32 ────────────────────────
      // Mantén pulsado la esquina superior derecha en el recorrido
      Positioned(
        top: 12,
        right: 12,
        child: GestureDetector(
          onLongPress: () => _beaconService.simulateTrigger(_index + 1),
          child: const SizedBox(width: 48, height: 48),
        ),
      ),
    ],   // cierra Stack children
  ),     // cierra Stack
      ),     // cierra GestureDetector (doble toque = pausa)
);       // cierra Scaffold
  }
}

// =============================================================================
//  PERFIL
// =============================================================================

class PerfilScreen extends StatefulWidget {
  const PerfilScreen({super.key});
  @override
  State<PerfilScreen> createState() => _PerfilScreenState();
}

class _PerfilScreenState extends State<PerfilScreen> {
  bool _hasDisability = true;
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: HuellaLogo(),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            children: [
              const Text('Perfil',
                  style:
                      TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 16),
              Center(
                child: Column(
                  children: [
                    const CircleAvatar(
                        radius: 44,
                        backgroundColor: AppColors.yellow,
                        child: Icon(Icons.person,
                            size: 48, color: AppColors.ink)),
                    const SizedBox(height: 10),
                    const Text('Paulina Rojas',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w700)),
                    Text('paulina.rojas@correo.com',
                        style: TextStyle(color: _muted(context), fontSize: 13)),
                    const SizedBox(height: 12),
                    PrimaryButton(
                        label: 'Editar perfil',
                        icon: Icons.edit,
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const EditarPerfilScreen()))),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: _surface(context),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _border(context)),
                ),
                child: Column(
                  children: [
                    SwitchListTile(
                      value: _hasDisability,
                      activeThumbColor: AppColors.yellowDark,
                      onChanged: (v) => setState(() => _hasDisability = v),
                      title: const Text('¿Tienes alguna discapacidad?'),
                    ),
                    if (_hasDisability)
                      const ListTile(
                        leading: Icon(Icons.visibility_off,
                            color: AppColors.yellowDark),
                        title: Text('¿Cuál?'),
                        subtitle: Text('Discapacidad visual'),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: _border(context))),
                tileColor: _surface(context),
                leading:
                    const Icon(Icons.route, color: AppColors.yellowDark),
                title: const Text('Rutas guardadas'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const RutasGuardadasScreen())),
              ),
              const SizedBox(height: 20),
              const SectionLabel('Plan y apoyo'),
              const SizedBox(height: 10),
              // ── Asistente IA Premium (placeholder) ──────────────────────────
              Semantics(
                button: true,
                label:
                    'Asistente de inteligencia artificial, función premium, próximamente',
                child: GestureDetector(
                  onTap: () => _showComingSoon(
                      context,
                      'Asistente IA — Premium',
                      'Pregunta lo que quieras sobre cada sala, obra o lugar del recorrido.\n\n'
                          '"¿Qué había en esta sala?"\n'
                          '"Cuéntame más sobre este lugar"\n'
                          '"¿Dónde está la salida?"'),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFD97706), Color(0xFFF59E0B)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    child: Row(
                      children: [
                        const Icon(Icons.auto_awesome,
                            color: Colors.white, size: 26),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                const Text('Asistente IA',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15)),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.white
                                        .withValues(alpha: 0.25),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: const Text('PREMIUM',
                                      style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.8)),
                                ),
                              ]),
                              const SizedBox(height: 3),
                              const Text(
                                  '"¿Qué había aquí?" · "Cuéntame más" · "¿Dónde está la salida?"',
                                  style: TextStyle(
                                      color: Colors.white70, fontSize: 12)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text('Próx.',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              // ── Donaciones (placeholder) ─────────────────────────────────
              Semantics(
                button: true,
                label: 'Apoyar el proyecto con una donación, próximamente',
                child: GestureDetector(
                  onTap: () => _showComingSoon(
                      context,
                      'Apoyar el proyecto',
                      'Tu donación mantiene la accesibilidad completamente gratis para todos.\n\n'
                          'Como agradecimiento, tu nombre aparecerá en turquesa dentro de la app.'),
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF0D9488).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: const Color(0xFF0D9488), width: 1.5),
                    ),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    child: Row(
                      children: [
                        const Icon(Icons.volunteer_activism,
                            color: Color(0xFF0D9488), size: 26),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Apoyar el proyecto',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                      color: Color(0xFF0D9488))),
                              const SizedBox(height: 3),
                              Text(
                                  'Tu nombre aparece en turquesa como agradecimiento',
                                  style: TextStyle(
                                      fontSize: 12.5,
                                      color: const Color(0xFF0D9488)
                                          .withValues(alpha: 0.75))),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0D9488)
                                .withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text('Próx.',
                              style: TextStyle(
                                  color: Color(0xFF0D9488),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => _showLogoutSheet(context),
                icon: const Icon(Icons.logout),
                label: const Text('Cerrar sesión'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.sos,
                  side: const BorderSide(color: AppColors.sos),
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// =============================================================================
//  EDITAR PERFIL
// =============================================================================

class EditarPerfilScreen extends StatefulWidget {
  const EditarPerfilScreen({super.key});
  @override
  State<EditarPerfilScreen> createState() => _EditarPerfilScreenState();
}

class _EditarPerfilScreenState extends State<EditarPerfilScreen> {
  final _nombres = TextEditingController(text: 'Alberto');
  final _apellidos = TextEditingController(text: 'Rodríguez');
  final _correo = TextEditingController(text: 'alberto.rod@email.com');
  final _pass = TextEditingController(text: 'password123');
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        announce(context,
            'Editar perfil. Campos: nombres, apellidos, correo y contraseña. Di confirmar para guardar.');
      }
    });
  }

  @override
  void dispose() {
    _nombres.dispose();
    _apellidos.dispose();
    _correo.dispose();
    _pass.dispose();
    super.dispose();
  }

  Widget _field(String label, TextEditingController c, {Widget? suffix, bool obscure = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(),
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1,
                color: _muted(context))),
        const SizedBox(height: 6),
        TextField(
          controller: c,
          obscureText: obscure,
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: _surface(context),
            suffixIcon: suffix,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: _border(context))),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: _border(context))),
          ),
        ),
        const SizedBox(height: 14),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Editar Perfil'),
        actions: const [SosButton()],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Center(
            child: Stack(
              alignment: Alignment.bottomRight,
              children: [
                const CircleAvatar(
                    radius: 44,
                    backgroundColor: AppColors.yellow,
                    child:
                        Icon(Icons.person, size: 48, color: AppColors.ink)),
                Container(
                  decoration: const BoxDecoration(
                      color: AppColors.ink, shape: BoxShape.circle),
                  padding: const EdgeInsets.all(6),
                  child: const Icon(Icons.camera_alt,
                      size: 16, color: Colors.white),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _field('Nombres', _nombres),
          _field('Apellidos', _apellidos),
          _field('Correo', _correo),
          _field('Contraseña', _pass,
              obscure: _obscure,
              suffix: IconButton(
                icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
                onPressed: () => setState(() => _obscure = !_obscure),
              )),
          const SizedBox(height: 4),
          GradientButton(
            label: 'Confirmar',
            icon: Icons.check,
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('Perfil actualizado')));
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }
}

// =============================================================================
//  AJUSTES DE ACCESIBILIDAD (conectados al estado real)
// =============================================================================

class AjustesScreen extends StatelessWidget {
  const AjustesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppStateScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: HuellaLogo(),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            children: [
              const Text('Ajustes de accesibilidad',
                  style:
                      TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 14),
              _ToggleCard(
                title: 'Modo offline',
                subtitle: 'Descarga los audios para usar sin internet.',
                value: s.offlineMode,
                onChanged: s.setOffline,
              ),
              _ToggleCard(
                title: 'Modo lectura',
                subtitle:
                    'La app lee en voz alta cada pantalla y sus funciones automáticamente.',
                value: s.readingMode,
                onChanged: s.setReadingMode,
              ),
              _ToggleCard(
                title: 'Alto contraste',
                subtitle: 'Fondo oscuro y texto de máximo contraste.',
                value: s.highContrast,
                onChanged: s.setHighContrast,
              ),
              const SizedBox(height: 8),
              _SliderCard(
                title: 'Tamaño de fuente',
                value: s.textScale,
                min: 0.8,
                max: 1.6,
                leading: const Text('A', style: TextStyle(fontSize: 13)),
                trailing: const Text('A', style: TextStyle(fontSize: 22)),
                onChanged: s.setTextScale,
                preview: 'Texto de ejemplo',
              ),
              _SliderCard(
                title: 'Velocidad de la voz',
                value: s.voiceSpeed,
                min: 0.5,
                max: 2.0,
                leading: const Icon(Icons.timer_outlined, size: 18),
                trailing: Text('${s.voiceSpeed.toStringAsFixed(1)}x',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                onChanged: s.setVoiceSpeed,
              ),
              _ToggleCard(
                title: 'Comando por voz / botón lateral',
                subtitle:
                    'Activa el asistente con la voz o pulsando dos veces el botón de bajar volumen.',
                value: s.voiceCommands,
                onChanged: s.setVoiceCommands,
              ),
              ListTile(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: _border(context))),
                tileColor: _surface(context),
                title: const Text('Idioma'),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(s.language, style: TextStyle(color: _muted(context))),
                  const Icon(Icons.chevron_right),
                ]),
                onTap: () {},
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.yellow.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.info_outline,
                        color: AppColors.yellowDark, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: RichText(
                        text: TextSpan(
                          style: DefaultTextStyle.of(context).style.copyWith(
                              fontSize: 13, height: 1.35),
                          children: const [
                            TextSpan(
                                text: 'Tu experiencia importa. ',
                                style:
                                    TextStyle(fontWeight: FontWeight.w700)),
                            TextSpan(
                                text:
                                    'Huella Sonora está diseñada para ser totalmente inclusiva. Si necesitas ayuda, pulsa el botón SOS.'),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ToggleCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _ToggleCard(
      {required this.title,
      required this.subtitle,
      required this.value,
      required this.onChanged});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        decoration: BoxDecoration(
          color: _surface(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _border(context)),
        ),
        child: SwitchListTile(
          value: value,
          onChanged: onChanged,
          activeThumbColor: AppColors.yellowDark,
          title: Text(title,
              style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text(subtitle,
              style: TextStyle(fontSize: 12.5, color: _muted(context))),
        ),
      ),
    );
  }
}

// =============================================================================
//  MODAL PRÓXIMAMENTE
// =============================================================================

void _showComingSoon(BuildContext context, String title, String description) {
  showDialog<void>(
    context: context,
    builder: (_) => AlertDialog(
      title: Text(title),
      content: Text(description),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Entendido'),
        ),
      ],
    ),
  );
}

// =============================================================================
//  MODAL DE CERRAR SESIÓN
// =============================================================================

void _showLogoutSheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => Padding(
      padding: const EdgeInsets.all(16),
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
        decoration: BoxDecoration(
          color: Theme.of(ctx).colorScheme.surface,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.sos.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.exit_to_app,
                  color: AppColors.sos, size: 32),
            ),
            const SizedBox(height: 20),
            const Text(
              '¿Estás seguro que deseas cerrar sesión?',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            Text(
              'Tendrás que volver a ingresar tus credenciales para acceder a tu historial sonoro.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: _muted(ctx), fontSize: 14, height: 1.4),
            ),
            const SizedBox(height: 24),
            // Confirmar cierre de sesión
            Material(
              color: AppColors.ink,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  Navigator.of(ctx).pop();
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(
                        builder: (_) => const LoginScreen()),
                    (r) => false,
                  );
                },
                child: Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(minHeight: 52),
                  alignment: Alignment.center,
                  child: const Text(
                    'Sí, cerrar sesión',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 16),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            // Cancelar
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => Navigator.of(ctx).pop(),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  side: BorderSide(color: _border(ctx)),
                  foregroundColor:
                      Theme.of(ctx).colorScheme.onSurface,
                ),
                child: const Text(
                  'No, mantener sesión',
                  style: TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 15),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

// =============================================================================
//  RUTAS GUARDADAS
// =============================================================================

class RutasGuardadasScreen extends StatelessWidget {
  const RutasGuardadasScreen({super.key});

  static List<Place> get _allPlaces {
    final combined = <Place>[
      ...centrosArqueologicos,
      ...museos,
      sacsayhuaman,
    ];
    final seen = <String>{};
    return combined.where((p) => seen.add(p.name)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final savedCount = _savedNotifier.value.length;
    return ScreenAnnouncer(
      text: savedCount == 0
          ? 'Rutas guardadas. No tienes rutas guardadas todavía.'
          : 'Rutas guardadas. Tienes $savedCount ${savedCount == 1 ? "ruta" : "rutas"} guardadas.',
      child: Scaffold(
      appBar: AppBar(
        title: const HuellaLogo(),
        actions: const [SosButton()],
      ),
      body: ValueListenableBuilder<Set<String>>(
        valueListenable: _savedNotifier,
        builder: (context, saved, _) {
          final savedPlaces =
              _allPlaces.where((p) => saved.contains(p.name)).toList();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Rutas Guardadas',
                      style: TextStyle(
                          fontSize: 26, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tus destinos favoritos listos para explorar.',
                      style:
                          TextStyle(color: _muted(context), fontSize: 14),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: savedPlaces.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.bookmark_border,
                                  size: 64, color: _muted(context)),
                              const SizedBox(height: 12),
                              Text(
                                'No tienes rutas guardadas',
                                style: TextStyle(
                                    color: _muted(context),
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Guarda lugares desde la pantalla de detalle.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    color: _muted(context), fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding:
                            const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        itemCount: savedPlaces.length,
                        itemBuilder: (_, i) {
                          final place = savedPlaces[i];
                          return _SavedRouteCard(
                            place: place,
                            onRemove: () => _toggleSave(place),
                            onStart: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    PlaceDetailScreen(place: place),
                              ),
                            ),
                          );
                        },
                      ),
              ),
              // decoración de olas inferior
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.waves, color: _muted(context), size: 26),
                      const SizedBox(width: 4),
                      Icon(Icons.waves, color: _muted(context), size: 26),
                      const SizedBox(width: 4),
                      Icon(Icons.waves, color: _muted(context), size: 26),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
      ),
    );
  }
}

class _SavedRouteCard extends StatelessWidget {
  final Place place;
  final VoidCallback onRemove;
  final VoidCallback onStart;
  const _SavedRouteCard({
    required this.place,
    required this.onRemove,
    required this.onStart,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${place.name}, ${place.location}. Ruta guardada.',
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: _surface(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _border(context)),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: place.tint,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child:
                        Icon(place.icon, color: Colors.white, size: 34),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                place.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15),
                              ),
                            ),
                            GestureDetector(
                              onTap: onRemove,
                              child: const Padding(
                                padding: EdgeInsets.only(left: 8),
                                child: Icon(Icons.bookmark,
                                    color: AppColors.sos, size: 22),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(Icons.place_outlined,
                                size: 14, color: _muted(context)),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                place.location,
                                style: TextStyle(
                                    fontSize: 12.5,
                                    color: _muted(context)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Material(
                color: AppColors.ink,
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: onStart,
                  child: Container(
                    width: double.infinity,
                    height: 44,
                    alignment: Alignment.center,
                    child: const Text(
                      'Iniciar recorrido',
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 15),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SliderCard extends StatelessWidget {
  final String title;
  final double value, min, max;
  final Widget leading, trailing;
  final ValueChanged<double> onChanged;
  final String? preview;
  const _SliderCard(
      {required this.title,
      required this.value,
      required this.min,
      required this.max,
      required this.leading,
      required this.trailing,
      required this.onChanged,
      this.preview});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
        decoration: BoxDecoration(
          color: _surface(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _border(context)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
            Row(
              children: [
                leading,
                Expanded(
                  child: Slider(
                    value: value,
                    min: min,
                    max: max,
                    activeColor: AppColors.yellowDark,
                    onChanged: onChanged,
                  ),
                ),
                trailing,
              ],
            ),
            if (preview != null)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 4),
                padding: const EdgeInsets.symmetric(vertical: 10),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: AppColors.yellow.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(8)),
                child: Text(preview!,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
          ],
        ),
      ),
    );
  }
}
