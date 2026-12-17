import 'dart:io';

import 'package:danzas_cusco_ar/core/bench/geo_log.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory tmp;

  setUp(() async => tmp = await Directory.systemTemp.createTemp('geo_log'));
  tearDown(() async => tmp.delete(recursive: true));

  test('la fila sigue el orden de las columnas y no rompe el CSV', () {
    final linea = GeoLog.fila(
      fecha: DateTime(2026, 12, 12, 10, 30, 5),
      sesion: '20261212-103000',
      so: 'android 16, "X"',
      escenario: 'gps_primer_fix_mapa',
      condicion: 'primera',
      latitud: -13.5167012,
      longitud: -71.9782034,
      precision: 4.26,
      velocidad: 0.5,
      tiempo: const Duration(microseconds: 1253418),
    );

    expect(
        linea,
        '2026-12-12T10:30:05.000,20261212-103000,android 16   X,'
        'gps_primer_fix_mapa,primera,-13.5167012,-71.9782034,4.3,0.50,1253.418');
    expect(linea.split(',').length, GeoLog.cabecera.split(',').length);
  });

  test('crea la carpeta y la cabecera una sola vez', () async {
    final ruta = '${tmp.path}/DanzasRA/geolocalizacion.csv';

    final primera = await GeoLog.abrir([ruta]);
    await primera.writeAsString('fila\n', mode: FileMode.append);
    final segunda = await GeoLog.abrir([ruta]);

    expect(await segunda.readAsLines(), [GeoLog.cabecera, 'fila']);
  });

  test('si la primera ruta no se puede escribir usa la siguiente', () async {
    // Un archivo donde debería ir una carpeta vuelve imposible la ruta.
    final bloqueo = await File('${tmp.path}/bloqueo').create();
    final alterna = '${tmp.path}/alterna.csv';

    final file = await GeoLog.abrir(['${bloqueo.path}/geo.csv', alterna]);

    expect(file.path, alterna);
  });
}
