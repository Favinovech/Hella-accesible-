import 'package:flutter/material.dart';
import 'core.dart';
import 'screens.dart';
import 'voice.dart';

void main() => runApp(const HuellaSonoraApp());

final navigatorKey = GlobalKey<NavigatorState>();

class HuellaSonoraApp extends StatefulWidget {
  const HuellaSonoraApp({super.key});
  @override
  State<HuellaSonoraApp> createState() => _HuellaSonoraAppState();
}

class _HuellaSonoraAppState extends State<HuellaSonoraApp> {
  final AppSettings _settings = AppSettings();
  bool _voiceSheetOpen = false;

  @override
  void initState() {
    super.initState();
    VolumeButtonService.instance.start(_onVolumeDownDoublePressed);
  }

  void _onVolumeDownDoublePressed() {
    if (!_settings.voiceCommands || _voiceSheetOpen) return;
    final context = navigatorKey.currentContext;
    if (context == null) return;
    _voiceSheetOpen = true;
    openGlobalVoiceSheet(context).whenComplete(() => _voiceSheetOpen = false);
  }

  @override
  void dispose() {
    VolumeButtonService.instance.stop();
    _settings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // AppStateScope expone el estado a todas las pantallas.
    // AnimatedBuilder reconstruye la app cuando cambian los ajustes
    // (tema de alto contraste y escala de fuente se aplican globalmente).
    return AppStateScope(
      settings: _settings,
      child: AnimatedBuilder(
        animation: _settings,
        builder: (context, _) {
          return MaterialApp(
            navigatorKey: navigatorKey,
            title: 'Huella Sonora',
            debugShowCheckedModeBanner: false,
            theme: _settings.highContrast
                ? buildHighContrastTheme()
                : buildLightTheme(),
            builder: (context, child) {
              return MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(_settings.textScale),
                ),
                child: child!,
              );
            },
            home: const LoginScreen(),
          );
        },
      ),
    );
  }
}
