import 'package:flutter/material.dart';

/// Paleta principal — estilo iOS claro con acento andino dorado
class AppColors {
  AppColors._();

  // ── Fondos ───────────────────────────────────────────────────────────────
  static const Color background      = Color(0xFFF6F3FA); // lavanda muy claro
  static const Color surface         = Color(0xFFFFFFFF); // blanco puro
  static const Color surface2        = Color(0xFFEFEBF6); // input / chips
  static const Color surfaceCard     = Color(0xFFFFFFFF); // tarjetas
  static const Color surfaceElevated = Color(0xFFE5E5EA); // separadores

  // ── Texto ────────────────────────────────────────────────────────────────
  static const Color textPrimary   = Color(0xFF1C1C1E); // label iOS
  static const Color textSecondary = Color(0xFF3C3C43); // label2
  static const Color textMuted     = Color(0xFF8E8E93); // label3 / placeholder

  // ── Acento cultural andino ───────────────────────────────────────────────
  static const Color gold      = Color(0xFFE3A71B); // dorado del logo
  static const Color goldLight = Color(0xFFF0C040); // dorado claro
  static const Color teal      = Color(0xFF3D2B8C); // violeta índigo del logo (color principal)
  static const Color ink       = Color(0xFF1B1145); // índigo profundo (fondos oscuros)
  static const Color magenta   = Color(0xFFE5365F); // magenta del pin del logo

  // ── Colores iOS sistema ───────────────────────────────────────────────────
  static const Color blue   = Color(0xFF007AFF);
  static const Color green  = Color(0xFF34C759);
  static const Color orange = Color(0xFFFF9500);
  static const Color red    = Color(0xFFFF3B30);
  static const Color purple = Color(0xFF8E44AD);

  // ── Separadores y bordes ─────────────────────────────────────────────────
  static const Color separator  = Color(0xFFE5E5EA);
  static const Color borderDim  = Color(0xFFD1D1D6);

  // ── Marcadores de mapa ───────────────────────────────────────────────────
  static const Color markerColor = Color(0xFFE5365F);

  // ── Colores por categoría de danza ────────────────────────────────────────
  static const Map<String, Color> categoryColors = {
    'Festiva'     : Color(0xFFFF9500), // naranja
    'Ancestral'   : Color(0xFF8E44AD), // púrpura
    'Comunitaria' : Color(0xFF34C759), // verde
    'Ritual'      : Color(0xFFFF3B30), // rojo
    'Naturaleza'  : Color(0xFF30D158), // verde esmeralda
  };

  static Color forCategory(String cat) =>
      categoryColors[cat] ?? blue;

  // ── Sombra estándar ──────────────────────────────────────────────────────
  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.07),
          blurRadius: 10,
          offset: const Offset(0, 3),
        ),
      ];

  static List<BoxShadow> get buttonShadow => [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.05),
          blurRadius: 6,
          offset: const Offset(0, 2),
        ),
      ];
}
