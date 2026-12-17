import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/config/api_config.dart';

/// Andamiaje de autenticación contra `POST /Authentication/Login`.
///
/// Los GET de lectura del catálogo de danzas NO requieren token; esto queda
/// disponible para las operaciones de escritura futuras (`Danza/Grabar`,
/// `Danza/Sincronizar/{id}`, `Multimedia/Grabar`, …). Aún no está conectado
/// a la UI. El Swagger no documenta el esquema de la respuesta del login, así
/// que la extracción del token es tolerante.
class AuthRemoteDataSource {
  final http.Client _client;
  AuthRemoteDataSource({http.Client? client})
      : _client = client ?? http.Client();

  String? _token;
  String? get token => _token;
  bool get isAuthenticated => _token != null && _token!.isNotEmpty;

  Future<void> login(String username, String password) async {
    final res = await _client
        .post(
          ApiConfig.login(),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({'username': username, 'password': password}),
        )
        .timeout(const Duration(seconds: 10));

    if (res.statusCode != 200) {
      throw Exception('Login → HTTP ${res.statusCode}: ${res.body}');
    }

    final dynamic body = jsonDecode(utf8.decode(res.bodyBytes));
    if (body is Map) {
      _token = (body['token'] ??
              body['jwtToken'] ??
              body['accessToken'] ??
              body['access_token'])
          ?.toString();
    } else if (body is String) {
      _token = body;
    }

    if (!isAuthenticated) {
      throw Exception('Login sin token reconocible en la respuesta: $body');
    }
  }

  void logout() => _token = null;

  /// Cabecera `Authorization` lista para adjuntar a peticiones autenticadas
  /// (vacía si no hay sesión).
  Map<String, String> authHeader() =>
      isAuthenticated ? {'Authorization': 'Bearer $_token'} : const {};
}
