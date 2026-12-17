import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Registro de mediciones de desempeño para la tesis (Capítulo IV).
///
/// Cada medición se imprime en consola con la etiqueta `[BENCH]` y, si la
/// app se compiló con `--dart-define=BENCH=true`, se agrega además como una
/// fila al archivo `bench.csv`:
///
/// * Android: `/sdcard/Android/data/com.unsaac.danzas_cusco_ar/files/bench.csv`
///   (se copia a la PC con `adb pull`, sin root).
/// * iOS / otros: carpeta de documentos de la app.
///
/// Columnas del CSV:
/// `fecha_hora,sesion,modo,so,escenario,objeto,condicion,resultado,valor_ms,extra`
///
/// * `sesion`: identificador del proceso (cambia en cada arranque en frío).
/// * `modo`: `release`, `profile` o `debug` (las mediciones válidas son en
///   `release` o `profile`; en `debug` los tiempos salen inflados).
/// * `condicion`: `primera` si es la primera medición de ese
///   escenario/objeto en el proceso, `repetida` en las siguientes (permite
///   separar el efecto de las cachés).
/// * `resultado`: `ok` o `error`.
/// * `valor_ms`: milisegundos con resolución de microsegundos (reloj
///   monotónico de [Stopwatch]); vacío en los eventos sin duración.
class Bench {
  Bench._();

  /// Activa la escritura del CSV. Compilar con `--dart-define=BENCH=true`.
  static const bool enabled = bool.fromEnvironment('BENCH');

  /// Solo para las pruebas automatizadas de arranque en frío: la pantalla
  /// de bienvenida pasa sola al inicio. Compilar con
  /// `--dart-define=BENCH_AUTO=true` (nunca en la versión publicada).
  static const bool autoNavegar = bool.fromEnvironment('BENCH_AUTO');

  static const String _archivo = 'bench.csv';
  static const String _cabecera =
      'fecha_hora,sesion,modo,so,escenario,objeto,condicion,resultado,valor_ms,extra';

  static final String _sesion = _crearSesion();

  /// Identificador del proceso, compartido con `GeoLog`.
  static String get sesion => _sesion;
  static final Set<String> _vistos = <String>{};
  static final Map<String, Stopwatch> _timers = <String, Stopwatch>{};
  static Future<void> _cola = Future<void>.value();
  static File? _file;

  static String get _modo =>
      kReleaseMode ? 'release' : (kProfileMode ? 'profile' : 'debug');

  static String get _so {
    if (kIsWeb) return 'web';
    return '${Platform.operatingSystem} ${Platform.operatingSystemVersion}';
  }

  static String _crearSesion() {
    final t = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${t.year}${two(t.month)}${two(t.day)}-'
        '${two(t.hour)}${two(t.minute)}${two(t.second)}';
  }

  // ── Cronómetros con nombre (cuando inicio y fin están en clases distintas)
  /// Inicia (o reinicia) un cronómetro identificado por [id].
  static void start(String id) {
    _timers[id] = Stopwatch()..start();
  }

  /// Detiene el cronómetro [id] y devuelve su duración (o `null` si no se
  /// había iniciado).
  static Duration? stop(String id) {
    final sw = _timers.remove(id);
    if (sw == null) return null;
    sw.stop();
    return sw.elapsed;
  }

  // ── Registro ────────────────────────────────────────────────────────────
  /// Registra una medición de duración.
  static void record(
    String escenario,
    String objeto,
    Duration duracion, {
    bool ok = true,
    String extra = '',
    String? condicion,
  }) {
    final cond = condicion ?? _condicion(escenario, objeto);
    final ms = duracion.inMicroseconds / 1000.0;
    debugPrint('[BENCH] $escenario | $objeto | $cond | '
        '${ok ? 'ok' : 'ERROR'} | ${ms.toStringAsFixed(3)} ms'
        '${extra.isEmpty ? '' : ' | $extra'}');
    _escribir(escenario, objeto, cond, ok ? 'ok' : 'error',
        ms.toStringAsFixed(3), extra);
  }

  /// Registra un evento sin duración (inicio de sesión, error no capturado...).
  static void event(String escenario, {String objeto = '', String extra = ''}) {
    debugPrint('[BENCH] $escenario | $objeto${extra.isEmpty ? '' : ' | $extra'}');
    final esError = escenario.startsWith('error');
    _escribir(escenario, objeto, '', esError ? 'error' : 'ok', '', extra);
  }

  static String _condicion(String escenario, String objeto) =>
      _vistos.add('$escenario|$objeto') ? 'primera' : 'repetida';

  static void _escribir(String escenario, String objeto, String condicion,
      String resultado, String valorMs, String extra) {
    if (!enabled || kIsWeb) return;
    final linea = [
      DateTime.now().toIso8601String(),
      _sesion,
      _modo,
      _csv(_so),
      _csv(escenario),
      _csv(objeto),
      condicion,
      resultado,
      valorMs,
      _csv(extra),
    ].join(',');
    // La escritura en disco ocurre después de tomar el tiempo y en una cola
    // serializada, para no alterar la medición ni intercalar líneas.
    _cola = _cola.then((_) => _append(linea)).catchError((Object e) {
      debugPrint('[BENCH] no se pudo escribir $_archivo: $e');
    });
  }

  /// Elimina comas, comillas y saltos de línea para mantener un CSV simple.
  static String _csv(String s) =>
      s.replaceAll(RegExp(r'[,\r\n"]'), ' ').trim();

  static Future<void> _append(String linea) async {
    final file = _file ??= await _abrir();
    await file.writeAsString('$linea\n', mode: FileMode.append, flush: true);
  }

  static Future<File> _abrir() async {
    Directory? dir;
    if (Platform.isAndroid) dir = await getExternalStorageDirectory();
    dir ??= await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/$_archivo');
    if (!await file.exists() || await file.length() == 0) {
      await file.writeAsString('$_cabecera\n', flush: true);
    }
    debugPrint('[BENCH] registro CSV: ${file.path}');
    return file;
  }
}
