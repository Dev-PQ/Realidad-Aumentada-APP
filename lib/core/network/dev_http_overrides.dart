// Instala (solo en debug/profile) un HttpOverrides que confía en el
// certificado autofirmado del servidor de desarrollo de la API.
//
// La implementación real vive en `dev_http_overrides_io.dart` (usa `dart:io`);
// en Web se resuelve al stub no-op.
export 'dev_http_overrides_stub.dart'
    if (dart.library.io) 'dev_http_overrides_io.dart';
