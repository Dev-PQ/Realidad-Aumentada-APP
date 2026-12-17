import 'package:flutter/foundation.dart';

import 'app_config.dart';

/// Configuración del servicio `Danzas_RA_GE.WebApi` (.NET + SQL Server).
///
/// [baseUrl] se resuelve por precedencia:
/// 1. `--dart-define=API_BASE_URL=...` si se pasó al compilar/ejecutar
///    (ej. `flutter run --dart-define=API_BASE_URL=http://172.20.10.9:8081`).
/// 2. `assets/config/app_config.json` → `api_base_url` (editable sin
///    recompilar en debug: basta un hot restart).
/// 3. Emulador Android: `https://10.0.2.2:7294` (10.0.2.2 = `localhost` del
///    anfitrión). Escritorio e iOS Simulator: `https://localhost:7294`.
///
/// El servidor de desarrollo HTTPS usa un certificado autofirmado; ver
/// `core/network/dev_http_overrides.dart`.
class ApiConfig {
  const ApiConfig._();

  static const String _override =
      String.fromEnvironment('API_BASE_URL', defaultValue: '');

  static String get baseUrl {
    if (_override.isNotEmpty) return _stripTrailingSlash(_override);
    final fromFile = AppConfig.apiBaseUrl;
    if (fromFile.isNotEmpty) return _stripTrailingSlash(fromFile);
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://172.20.10.9:8081';
    }
    return 'http://172.20.10.9:8081';
  }

  static String _stripTrailingSlash(String s) =>
      s.endsWith('/') ? s.substring(0, s.length - 1) : s;

  // ── Danza ────────────────────────────────────────────────────────────────
  static Uri danzaListar() => Uri.parse('$baseUrl/api/Danza/Listar');
  static Uri danzaRecuperar(String danzaId) =>
      Uri.parse('$baseUrl/api/Danza/Recuperar/$danzaId');

  // ── Recursos relacionados ────────────────────────────────────────────────
  static Uri ubicacionListar() => Uri.parse('$baseUrl/api/Ubicacion/Listar');
  static Uri multimediaListar() => Uri.parse('$baseUrl/api/Multimedia/Listar');
  /// [width] (solo imágenes): pide al servicio una versión reducida (JPEG,
  /// ancho máximo en px). Si el servicio no lo soporta, devuelve el original.
  static Uri multimediaArchivo(int multimediaId, {int? width}) => Uri.parse(
      '$baseUrl/api/Multimedia/Archivo/$multimediaId'
      '${width == null ? '' : '?w=$width'}');
  static Uri categoriaListar() => Uri.parse('$baseUrl/api/Categoria/Listar');
  static Uri distritoListar() => Uri.parse('$baseUrl/api/Distrito/Listar');
  static Uri provinciaListar() => Uri.parse('$baseUrl/api/Provincia/Listar');
  static Uri departamentoListar() =>
      Uri.parse('$baseUrl/api/Departamento/Listar');

  // ── Autenticación (para POST futuros) ────────────────────────────────────
  static Uri login() => Uri.parse('$baseUrl/Authentication/Login');
}
