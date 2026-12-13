import 'package:flutter/material.dart';

import '../domain/modelos.dart';

/// Tema visual de la aplicación: sobrio, con tonos suaves y buen contraste.
/// Modo oscuro por defecto y modo claro opcional. Para ajustar colores o la
/// tipografía basta con editar este archivo.
class TemaApp {
  static ThemeData oscuro() => _construir(_esquemaOscuro, _fondoOscuro);

  static ThemeData claro() => _construir(_esquemaClaro, _fondoClaro);

  static const Color _fondoOscuro = Color(0xFF14171C);
  static const Color _fondoClaro = Color(0xFFF4F6F8);

  static const ColorScheme _esquemaOscuro = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFF7FB8AE),
    onPrimary: Color(0xFF0F2A27),
    secondary: Color(0xFF9AA7BD),
    onSecondary: Color(0xFF141A24),
    error: Color(0xFFE59A9A),
    onError: Color(0xFF2A1010),
    surface: Color(0xFF1B2027),
    onSurface: Color(0xFFE4E7EC),
    onSurfaceVariant: Color(0xFFA7AFBB),
    outline: Color(0xFF5A6370),
    outlineVariant: Color(0xFF2E353F),
  );

  static const ColorScheme _esquemaClaro = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF2F7F76),
    onPrimary: Color(0xFFFFFFFF),
    secondary: Color(0xFF5B6B84),
    onSecondary: Color(0xFFFFFFFF),
    error: Color(0xFFB3473F),
    onError: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    onSurface: Color(0xFF1D232B),
    onSurfaceVariant: Color(0xFF5C6672),
    outline: Color(0xFF8A94A1),
    outlineVariant: Color(0xFFD7DCE3),
  );

  static ThemeData _construir(ColorScheme esquema, Color fondo) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: esquema,
      scaffoldBackgroundColor: fondo,
      fontFamily: 'Nunito',
      fontFamilyFallback: const ['Segoe UI', 'Roboto', 'Arial'],
    );
  }
}

/// Colores de la etiqueta de plazo ("Vencida", "Vence hoy"...), suaves y
/// distintos entre sí para no depender solo del texto.
({Color fondo, Color texto}) coloresDePlazo(
  String etiqueta,
  Brightness brillo,
) {
  final oscuro = brillo == Brightness.dark;
  switch (etiqueta) {
    case 'Vencida':
      return oscuro
          ? (fondo: const Color(0xFF3A2528), texto: const Color(0xFFE9A3A3))
          : (fondo: const Color(0xFFF6DEDC), texto: const Color(0xFF8E2F2A));
    case 'Vence hoy':
      return oscuro
          ? (fondo: const Color(0xFF3A3123), texto: const Color(0xFFE6BF7A))
          : (fondo: const Color(0xFFF7EBD0), texto: const Color(0xFF7A5410));
    case 'Vence mañana':
      return oscuro
          ? (fondo: const Color(0xFF23323F), texto: const Color(0xFF9CC3E6))
          : (fondo: const Color(0xFFDDEAF6), texto: const Color(0xFF28567F));
    default:
      return oscuro
          ? (fondo: const Color(0xFF262C34), texto: const Color(0xFFA7AFBB))
          : (fondo: const Color(0xFFE6EAEF), texto: const Color(0xFF4A5461));
  }
}

/// Color con el que se muestra cada nivel de importancia.
Color colorDeImportancia(Importancia nivel, ColorScheme esquema) {
  switch (nivel) {
    case Importancia.alta:
      return esquema.error;
    case Importancia.media:
      return esquema.primary;
    case Importancia.baja:
      return esquema.onSurfaceVariant;
  }
}
