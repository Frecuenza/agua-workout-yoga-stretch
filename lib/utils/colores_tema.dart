import 'package:flutter/material.dart';

/// Colores que se adaptan al tema para que el texto siga siendo legible
/// tanto en modo claro como en modo oscuro.
///
/// En claro se conserva la paleta crema/marrón original. En oscuro los paneles
/// usan superficies del tema y el texto acrecentado/secondary se aclara, para
/// evitar texto blanco sobre fondos claros.
class ColoresTema {
  static const Color crema = Color(0xFFF9F5F0);
  static const Color bordeCrema = Color(0xFFE8D5C4);
  static const Color marron = Color(0xFF8B7355);
  static const Color verde = Color(0xFF6B8E5A);
  static const Color verdeClaro = Color(0xFFA8D08D);

  static bool oscuro(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  /// Fondo de paneles (descripción, instrucciones).
  static Color fondoPanel(BuildContext context) => oscuro(context)
      ? Theme.of(context).colorScheme.surfaceContainerHighest
      : crema;

  /// Borde de paneles.
  static Color bordePanel(BuildContext context) => oscuro(context)
      ? Theme.of(context).colorScheme.outlineVariant
      : bordeCrema;

  /// Texto secundario y ayudas.
  static Color textoSecundario(BuildContext context) =>
      oscuro(context) ? Theme.of(context).colorScheme.onSurfaceVariant : marron;

  /// Títulos de sección y acentos.
  static Color acento(BuildContext context) =>
      oscuro(context) ? verdeClaro : verde;
}
