import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

/// Configuración de la app leída desde `assets/config/app_config.json`.
///
/// Se carga una sola vez al arranque: llama a [AppConfig.load] en `main()`
/// (tras `WidgetsFlutterBinding.ensureInitialized()` y antes de `runApp`).
/// Si el archivo falta o el JSON es inválido, se ignora y se usan los
/// valores por defecto definidos en cada consumidor (p. ej. [ApiConfig]).
class AppConfig {
  const AppConfig._();

  static const String _assetPath = 'assets/config/app_config.json';

  static Map<String, dynamic> _values = const {};
  static bool _loaded = false;

  static Future<void> load() async {
    if (_loaded) return;
    try {
      final raw = await rootBundle.loadString(_assetPath);
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) _values = decoded;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[AppConfig] no se pudo leer $_assetPath: $e');
      }
    }
    _loaded = true;
  }

  /// URL base del API definida en el archivo, o cadena vacía si no está.
  /// [ApiConfig] decide la precedencia final frente al `--dart-define`.
  static String get apiBaseUrl {
    final v = _values['api_base_url'];
    return v is String ? v.trim() : '';
  }
}
