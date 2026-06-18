import 'package:flutter/material.dart';

/// Paleta de Huella Sonora (basada en el Figma: crema + amarillo, acento morado).
class AppColors {
  static const cream = Color(0xFFFAF6EC); // fondo claro
  static const surface = Color(0xFFFFFFFF); // tarjetas
  static const yellow = Color(0xFFF6C915); // acento principal
  static const yellowDark = Color(0xFFD9AE07);
  static const ink = Color(0xFF1C1B1A); // texto
  static const muted = Color(0xFF6B6A66); // texto secundario
  static const line = Color(0xFFEAE3D2); // bordes suaves
  static const sos = Color(0xFFE5383B); // emergencia
  static const purpleA = Color(0xFFA855F7); // gradiente recorrido
  static const purpleB = Color(0xFFEC4899);
  static const highlight = Color(0xFFFCE96A); // resaltado de narración

  // Alto contraste
  static const hcBg = Color(0xFF000000);
  static const hcSurface = Color(0xFF141414);
  static const hcText = Color(0xFFFFFFFF);
  static const hcAccent = Color(0xFFFFD400);
}

/// Estado global de accesibilidad. Cambia el comportamiento real de la app.
class AppSettings extends ChangeNotifier {
  bool highContrast = false;
  double textScale = 1.0; // 0.8 – 1.6
  double voiceSpeed = 1.0; // 0.5 – 2.0
  bool offlineMode = true;
  bool readingMode = true; // muestra el texto de la narración
  bool voiceCommands = true;
  String language = 'Español';

  void setHighContrast(bool v) {
    highContrast = v;
    notifyListeners();
  }

  void setTextScale(double v) {
    textScale = v.clamp(0.8, 1.6);
    notifyListeners();
  }

  void setVoiceSpeed(double v) {
    voiceSpeed = v.clamp(0.5, 2.0);
    notifyListeners();
  }

  void setOffline(bool v) {
    offlineMode = v;
    notifyListeners();
  }

  void setReadingMode(bool v) {
    readingMode = v;
    notifyListeners();
  }

  void setVoiceCommands(bool v) {
    voiceCommands = v;
    notifyListeners();
  }

  void setLanguage(String v) {
    language = v;
    notifyListeners();
  }
}

/// Acceso al estado desde cualquier pantalla: `AppStateScope.of(context)`.
class AppStateScope extends InheritedNotifier<AppSettings> {
  const AppStateScope({
    super.key,
    required AppSettings settings,
    required super.child,
  }) : super(notifier: settings);

  static AppSettings of(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<AppStateScope>();
    assert(scope != null, 'AppStateScope no encontrado en el árbol');
    return scope!.notifier!;
  }
}

/// Tema claro (modo normal).
ThemeData buildLightTheme() {
  final base = ThemeData(useMaterial3: true, brightness: Brightness.light);
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.cream,
    colorScheme: const ColorScheme.light(
      primary: AppColors.ink,
      secondary: AppColors.yellow,
      surface: AppColors.surface,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.cream,
      foregroundColor: AppColors.ink,
      elevation: 0,
      centerTitle: false,
    ),
    textTheme: base.textTheme.apply(
      bodyColor: AppColors.ink,
      displayColor: AppColors.ink,
    ),
    dividerColor: AppColors.line,
  );
}

/// Tema de alto contraste (fondo negro, texto blanco, acento amarillo intenso).
ThemeData buildHighContrastTheme() {
  final base = ThemeData(useMaterial3: true, brightness: Brightness.dark);
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.hcBg,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.hcAccent,
      secondary: AppColors.hcAccent,
      surface: AppColors.hcSurface,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.hcBg,
      foregroundColor: AppColors.hcText,
      elevation: 0,
      centerTitle: false,
    ),
    textTheme: base.textTheme.apply(
      bodyColor: AppColors.hcText,
      displayColor: AppColors.hcText,
    ),
    dividerColor: const Color(0xFF333333),
  );
}
