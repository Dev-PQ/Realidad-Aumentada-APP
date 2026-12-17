import 'dart:io';
import 'package:flutter/foundation.dart';

/// Acepta el certificado autofirmado del servidor de desarrollo de la API
/// (`https://localhost:7294` y `https://10.0.2.2:7294` desde el emulador).
///
/// Solo se instala en builds de depuración/perfil; en release la validación
/// TLS queda intacta. Afecta a `dart:io HttpClient`, por lo que también cubre
/// las descargas de `package:http` y de `cached_network_image`. Las capas
/// nativas (WebView de `model_viewer_plus`, `audioplayers`) NO lo respetan:
/// esos recursos se descargan aparte y se sirven como archivo local.
void installDevHttpOverrides() {
  if (kReleaseMode) return;
  HttpOverrides.global = _DevHttpOverrides();
}

class _DevHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)
      ..badCertificateCallback =
          (cert, host, port) => host == 'localhost' || host == '10.0.2.2';
  }
}
