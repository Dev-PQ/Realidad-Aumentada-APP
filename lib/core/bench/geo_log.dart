import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'bench.dart';

/// Registro de las posiciones GNSS obtenidas durante las pruebas (objetivo
/// específico 3), activo solo con `--dart-define=BENCH=true`.
///
/// En Android escribe `Download/DanzasRA/geolocalizacion.csv`, visible desde
/// el explorador de archivos del teléfono y conservado al desinstalar la app.
class GeoLog {
  GeoLog._();

  static const String cabecera = 'fecha_hora,sesion,so,escenario,condicion,'
      'latitud,longitud,precision_m,velocidad_m_s,tiempo_ms';

  static const String _descargas = '/storage/emulated/0/Download/DanzasRA';

  static final Set<String> _vistos = <String>{};
  static Future<void> _cola = Future<void>.value();
  static File? _file;

  static void registrar(
    String escenario, {
    required double latitud,
    required double longitud,
    required double precision,
    required double velocidad,
    required Duration tiempo,
  }) {
    if (!Bench.enabled || kIsWeb) return;
    final linea = fila(
      fecha: DateTime.now(),
      sesion: Bench.sesion,
      so: '${Platform.operatingSystem} ${Platform.operatingSystemVersion}',
      escenario: escenario,
      condicion: _vistos.add(escenario) ? 'primera' : 'repetida',
      latitud: latitud,
      longitud: longitud,
      precision: precision,
      velocidad: velocidad,
      tiempo: tiempo,
    );
    // Cola serializada: la escritura no altera el tiempo ya tomado ni
    // intercala líneas.
    _cola = _cola.then((_) async {
      final file = _file ??= await abrir(await _rutas());
      await file.writeAsString('$linea\n', mode: FileMode.append, flush: true);
    }).catchError((Object e) {
      debugPrint('[BENCH] no se pudo escribir la geolocalización: $e');
    });
  }

  static String fila({
    required DateTime fecha,
    required String sesion,
    required String so,
    required String escenario,
    required String condicion,
    required double latitud,
    required double longitud,
    required double precision,
    required double velocidad,
    required Duration tiempo,
  }) {
    String texto(String s) => s.replaceAll(RegExp(r'[,\r\n"]'), ' ').trim();
    return [
      fecha.toIso8601String(),
      texto(sesion),
      texto(so),
      texto(escenario),
      condicion,
      latitud.toStringAsFixed(7),
      longitud.toStringAsFixed(7),
      precision.toStringAsFixed(1),
      velocidad.toStringAsFixed(2),
      (tiempo.inMicroseconds / 1000.0).toStringAsFixed(3),
    ].join(',');
  }

  /// Devuelve el primer archivo de [rutas] en el que se puede escribir,
  /// creando su carpeta y la cabecera si hace falta.
  static Future<File> abrir(List<String> rutas) async {
    Object? error;
    for (final ruta in rutas) {
      try {
        final file = File(ruta);
        await file.parent.create(recursive: true);
        final nuevo = !await file.exists() || await file.length() == 0;
        await file.writeAsString(nuevo ? '$cabecera\n' : '',
            mode: FileMode.append, flush: true);
        debugPrint('[BENCH] geolocalización: ${file.path}');
        return file;
      } on FileSystemException catch (e) {
        error = e;
      }
    }
    throw error ?? StateError('sin rutas para la geolocalización');
  }

  static Future<List<String>> _rutas() async {
    final app = (Platform.isAndroid ? await getExternalStorageDirectory() : null) ??
        await getApplicationDocumentsDirectory();
    return [
      if (Platform.isAndroid) ...[
        '$_descargas/geolocalizacion.csv',
        // Tras reinstalar, Android no deja escribir en el archivo anterior.
        '$_descargas/geolocalizacion_${Bench.sesion}.csv',
      ],
      '${app.path}/geolocalizacion.csv',
    ];
  }
}
