import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/constants/app_colors.dart';

/// Muestra una imagen de danza desde asset local (`assets/images/...`)
/// o desde una URL de red (`http...`), según el prefijo de [path].
///
/// Las fotos del servicio (`/api/Multimedia/Archivo/{id}`) llegan sin
/// redimensionar — algunas pesan 2–10 MB a ~5000 px. Decodificarlas a
/// resolución completa agota la memoria y, en un carrusel, solo la primera
/// llega a renderizarse. Por eso se decodifican reducidas a [decodeWidth]
/// px de ancho (el archivo en disco se cachea una sola vez a tamaño real y
/// cada vista lo decodifica al tamaño que necesita). Pasa un [decodeWidth]
/// acorde al tamaño en pantalla — una miniatura no necesita 1280 px.
class DanceImage extends StatelessWidget {
  final String path;
  final BoxFit fit;
  final double? width;
  final double? height;
  final WidgetBuilder errorBuilder;

  /// Ancho máximo de decodificación en píxeles. `null` = resolución completa.
  final int? decodeWidth;

  const DanceImage({
    super.key,
    required this.path,
    required this.errorBuilder,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.decodeWidth = 1280,
  });

  @override
  Widget build(BuildContext context) {
    if (path.isEmpty) return errorBuilder(context);

    if (path.startsWith('http')) {
      return CachedNetworkImage(
        imageUrl: path,
        fit: fit,
        width: width,
        height: height,
        memCacheWidth: decodeWidth,
        fadeInDuration: const Duration(milliseconds: 300),
        placeholder: (_, __) => Container(color: AppColors.surface2),
        errorWidget: (context, _, __) => errorBuilder(context),
      );
    }

    return Image.asset(
      path,
      fit: fit,
      width: width,
      height: height,
      cacheWidth: decodeWidth,
      errorBuilder: (context, _, __) => errorBuilder(context),
      frameBuilder: (_, child, frame, wasSync) {
        if (wasSync) return child;
        return AnimatedOpacity(
          opacity: frame == null ? 0 : 1,
          duration: const Duration(milliseconds: 300),
          child: child,
        );
      },
    );
  }
}
