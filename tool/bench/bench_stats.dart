// Estadísticos descriptivos de las mediciones de desempeño (Capítulo IV).
//
// Lee uno o más archivos:
//   * bench.csv generado por la app (lib/core/bench/bench.dart), y/o
//     arranque_android_*.csv generado por arranques_en_frio.ps1;
//   * el CSV de k6 (k6 run --out csv=...) generado con backend_k6.js.
//
// Uso (desde la carpeta Codigo):
//   dart tool/bench/bench_stats.dart [opciones] archivo1.csv [archivo2.csv ...]
//
// Opciones:
//   --descartar=N      descarta las N primeras mediciones de cada grupo de
//                      bench.csv (calentamiento). Por defecto 0.
//   --incluir-debug    incluye filas medidas en modo debug (por defecto se
//                      excluyen: en debug los tiempos salen inflados).
//   --latex=ARCHIVO    escribe las tablas en formato LaTeX (booktabs).
//   --resumen=ARCHIVO  escribe la tabla de estadísticos en CSV (para Excel).
//
// Para cada grupo (escenario, objeto, condición) calcula: n, media, mediana,
// desviación estándar muestral, mínimo, máximo, percentil 95 (interpolación
// lineal, como PERCENTIL.INC de Excel) e intervalo de confianza al 95 % de la
// media (t de Student). La valoración aplica los límites de Nielsen (1993)
// sobre la media: <= 1 s adecuado, <= 10 s aceptable, > 10 s inadecuado.

// Herramienta de línea de comandos: la salida por consola es su propósito.
// ignore_for_file: avoid_print
import 'dart:io';
import 'dart:math' as math;

// ───────────────────────────── Modelo ──────────────────────────────────────

class Medicion {
  final String escenario;
  final String objeto;
  final String condicion;
  final bool ok;
  final double? ms;
  final String sesion;
  const Medicion(this.escenario, this.objeto, this.condicion, this.ok, this.ms,
      this.sesion);
}

class Estadisticos {
  final String escenario, objeto, condicion;
  final int n;
  final double media, mediana, de, min, max, p95, icInf, icSup;
  Estadisticos(this.escenario, this.objeto, this.condicion, List<double> v)
      : n = v.length,
        media = _media(v),
        mediana = _percentil(v, 50),
        de = _de(v),
        min = v.reduce(math.min),
        max = v.reduce(math.max),
        p95 = _percentil(v, 95),
        icInf = _media(v) - _margen(v),
        icSup = _media(v) + _margen(v);

  String get valoracion {
    // El intervalo entre posiciones no es un tiempo de espera del usuario.
    if (escenario == 'gps_intervalo_actualizacion') return '---';
    if (media <= 1000) return 'Adecuado';
    if (media <= 10000) return 'Aceptable';
    return 'Inadecuado';
  }
}

double _media(List<double> v) => v.reduce((a, b) => a + b) / v.length;

double _de(List<double> v) {
  if (v.length < 2) return 0;
  final m = _media(v);
  final s = v.fold<double>(0, (acc, x) => acc + (x - m) * (x - m));
  return math.sqrt(s / (v.length - 1));
}

/// Percentil con interpolación lineal (tipo 7, igual que PERCENTIL.INC).
double _percentil(List<double> v, double p) {
  final s = [...v]..sort();
  if (s.length == 1) return s.first;
  final h = (s.length - 1) * p / 100.0;
  final lo = h.floor();
  final hi = h.ceil();
  return s[lo] + (h - lo) * (s[hi] - s[lo]);
}

/// Valor crítico t de Student bilateral al 95 % (conservador entre tablas).
double _t95(int gl) {
  const tabla = [
    12.706, 4.303, 3.182, 2.776, 2.571, 2.447, 2.365, 2.306, 2.262, 2.228, //
    2.201, 2.179, 2.160, 2.145, 2.131, 2.120, 2.110, 2.101, 2.093, 2.086,
    2.080, 2.074, 2.069, 2.064, 2.060, 2.056, 2.052, 2.048, 2.045, 2.042,
  ];
  if (gl < 1) return double.nan;
  if (gl <= 30) return tabla[gl - 1];
  if (gl <= 40) return 2.042;
  if (gl <= 60) return 2.021;
  if (gl <= 120) return 2.000;
  return 1.980;
}

double _margen(List<double> v) =>
    v.length < 2 ? 0 : _t95(v.length - 1) * _de(v) / math.sqrt(v.length);

// ───────────────────────────── Lectura ─────────────────────────────────────

List<String> _partirCsv(String linea) {
  final campos = <String>[];
  final sb = StringBuffer();
  var comillas = false;
  for (var i = 0; i < linea.length; i++) {
    final c = linea[i];
    if (c == '"') {
      if (comillas && i + 1 < linea.length && linea[i + 1] == '"') {
        sb.write('"');
        i++;
      } else {
        comillas = !comillas;
      }
    } else if (c == ',' && !comillas) {
      campos.add(sb.toString());
      sb.clear();
    } else {
      sb.write(c);
    }
  }
  campos.add(sb.toString());
  return campos;
}

class Lectura {
  final List<Medicion> mediciones = [];
  /// Filas ya leídas de archivos con formato bench.csv: el archivo del
  /// teléfono es acumulativo, así que dos copias suyas comparten filas.
  final Set<String> filasVistas = {};
  int filasDuplicadas = 0;
  final Map<String, int> eventos = {}; // sesion_inicio, error_*, ...
  final Set<String> sesiones = {};
  int filasDebugExcluidas = 0;
  final Set<String> dispositivos = {};
}

void _leerArchivo(String ruta, Lectura out, {required bool incluirDebug}) {
  final lineas = File(ruta)
      .readAsLinesSync()
      .map((l) => l.replaceAll('﻿', '').trimRight())
      .where((l) => l.isNotEmpty)
      .toList();
  if (lineas.isEmpty) return;
  final cab = _partirCsv(lineas.first).map((c) => c.trim()).toList();
  int col(String nombre) => cab.indexOf(nombre);

  if (cab.contains('metric_name')) {
    // ── CSV de k6 ──────────────────────────────────────────────────────
    final iMetric = col('metric_name'), iValor = col('metric_value');
    final iName = col('name'), iStatus = col('status');
    final iExtra = col('extra_tags');
    for (final l in lineas.skip(1)) {
      final f = _partirCsv(l);
      if (f.length <= iValor || f[iMetric] != 'http_req_duration') continue;
      final extra = iExtra >= 0 && iExtra < f.length ? f[iExtra] : '';
      if (extra.contains('fase=calentamiento')) continue;
      final ms = double.tryParse(f[iValor]);
      final status = iStatus >= 0 && iStatus < f.length ? f[iStatus] : '';
      final nombre = iName >= 0 && iName < f.length ? f[iName] : '';
      out.mediciones.add(Medicion(
          'backend_k6', nombre, 'medicion', status == '200', ms, 'k6'));
    }
    return;
  }

  // ── bench.csv de la app / arranque_android_*.csv ───────────────────────
  final iEsc = col('escenario'), iObj = col('objeto'), iCond = col('condicion');
  final iRes = col('resultado'), iVal = col('valor_ms'), iModo = col('modo');
  final iSes = col('sesion'), iSo = col('so');
  if (iEsc < 0 || iVal < 0) {
    stderr.writeln('Aviso: $ruta no tiene el formato esperado; se omite.');
    return;
  }
  for (final l in lineas.skip(1)) {
    final f = _partirCsv(l);
    if (f.length < cab.length) continue;
    if (!out.filasVistas.add(l)) {
      out.filasDuplicadas++;
      continue;
    }
    final modo = iModo >= 0 ? f[iModo] : '';
    if (modo == 'debug' && !incluirDebug) {
      out.filasDebugExcluidas++;
      continue;
    }
    if (iSo >= 0 && f[iSo].isNotEmpty) out.dispositivos.add(f[iSo]);
    final sesion = iSes >= 0 ? f[iSes] : '';
    out.sesiones.add(sesion);
    final esc = f[iEsc];
    final valor = double.tryParse(f[iVal]);
    if (valor == null) {
      out.eventos[esc] = (out.eventos[esc] ?? 0) + 1;
      continue;
    }
    out.mediciones.add(Medicion(
      esc,
      iObj >= 0 ? f[iObj] : '',
      iCond >= 0 ? f[iCond] : '',
      iRes < 0 || f[iRes] == 'ok',
      valor,
      sesion,
    ));
  }
}

// ───────────────────────────── Presentación ────────────────────────────────

const _nombres = {
  'arranque_android': 'Arranque en frío (Android, TotalTime)',
  'backend_k6': 'Backend (k6, desde la PC)',
  'backend_dispositivo': 'Backend (desde el dispositivo)',
  'catalogo_datos': 'Catálogo: carga de datos',
  'catalogo_ui': 'Catálogo: primer cuadro con datos',
  'descarga_multimedia': 'Descarga de multimedia',
  'ra_ruta_modelo': 'RA: resolución de la ruta del modelo',
  'ra_visor_montado': 'RA: montaje del visor 3D',
  'ra_modelo_cargado': 'RA: carga completa del modelo',
  'gps_primer_fix_mapa': 'GPS: primera ubicación (mapa)',
  'gps_primer_fix_escaner': 'GPS: primera ubicación (escáner)',
  'gps_intervalo_actualizacion': 'GPS: intervalo entre actualizaciones',
};

String _nombre(String esc) => _nombres[esc] ?? esc;

String _fmt(double v) {
  if (v.isNaN) return '---';
  final a = v.abs();
  if (a < 1) return v.toStringAsFixed(3);
  if (a < 100) return v.toStringAsFixed(2);
  return v.toStringAsFixed(1);
}

String _tex(String s) => s
    .replaceAll(r'\', r'\textbackslash{}')
    .replaceAll('_', r'\_')
    .replaceAll('%', r'\%')
    .replaceAll('&', r'\&')
    .replaceAll('#', r'\#')
    .replaceAll(r'$', r'\$')
    .replaceAll('{', r'\{')
    .replaceAll('}', r'\}');

String _pad(String s, int w) => s.length >= w ? s : s + ' ' * (w - s.length);
String _padL(String s, int w) => s.length >= w ? s : ' ' * (w - s.length) + s;

/// Expande comodines (`resultados/*.csv`), ya que PowerShell no los expande
/// al invocar programas externos.
List<String> _expandir(String patron) {
  if (!patron.contains('*') && !patron.contains('?')) return [patron];
  final sep = patron.lastIndexOf(RegExp(r'[\\/]'));
  final dir = sep < 0 ? '.' : patron.substring(0, sep);
  final nombre = sep < 0 ? patron : patron.substring(sep + 1);
  final re = RegExp('^${RegExp.escape(nombre).replaceAll(r'\*', '.*').replaceAll(r'\?', '.')}\$',
      caseSensitive: false);
  final d = Directory(dir);
  if (!d.existsSync()) return [patron];
  final encontrados = d
      .listSync()
      .whereType<File>()
      .where((f) => re.hasMatch(f.uri.pathSegments.last))
      .map((f) => f.path)
      .toList()
    ..sort();
  return encontrados.isEmpty ? [patron] : encontrados;
}

// ─────────────────────────────── main ──────────────────────────────────────

void main(List<String> args) {
  var descartar = 0;
  var incluirDebug = false;
  String? latex, resumenCsv;
  final archivos = <String>[];
  for (final a in args) {
    if (a.startsWith('--descartar=')) {
      descartar = int.parse(a.split('=')[1]);
    } else if (a == '--incluir-debug') {
      incluirDebug = true;
    } else if (a.startsWith('--latex=')) {
      latex = a.substring('--latex='.length);
    } else if (a.startsWith('--resumen=')) {
      resumenCsv = a.substring('--resumen='.length);
    } else if (a == '-h' || a == '--help') {
      print('Uso: dart tool/bench/bench_stats.dart [--descartar=N] '
          '[--incluir-debug] [--latex=salida.tex] [--resumen=salida.csv] '
          'archivo1.csv [archivo2.csv ...]');
      return;
    } else {
      archivos.addAll(_expandir(a));
    }
  }
  if (archivos.isEmpty) {
    stderr.writeln('Indique al menos un archivo CSV (use --help).');
    exitCode = 64;
    return;
  }

  final lec = Lectura();
  for (final a in archivos) {
    if (!File(a).existsSync()) {
      stderr.writeln('No existe: $a');
      exitCode = 66;
      return;
    }
    _leerArchivo(a, lec, incluirDebug: incluirDebug);
  }
  if (lec.filasDuplicadas > 0) {
    stderr.writeln('Aviso: se ignoraron ${lec.filasDuplicadas} filas repetidas '
        '(copias del mismo bench.csv).');
  }
  if (lec.filasDebugExcluidas > 0) {
    stderr.writeln('Aviso: se excluyeron ${lec.filasDebugExcluidas} filas '
        'medidas en modo debug (use --incluir-debug para incluirlas).');
  }

  // Agrupar mediciones válidas (ok) por escenario/objeto/condición.
  final grupos = <String, List<double>>{};
  final porEscenarioCond = <String, List<double>>{};
  final objetosPorEsc = <String, Set<String>>{};
  final okErr = <String, List<int>>{}; // escenario -> [ok, error]
  for (final m in lec.mediciones) {
    final c = okErr.putIfAbsent(m.escenario, () => [0, 0]);
    m.ok ? c[0]++ : c[1]++;
    if (!m.ok || m.ms == null) continue;
    (grupos['${m.escenario}|${m.objeto}|${m.condicion}'] ??= []).add(m.ms!);
    (objetosPorEsc[m.escenario] ??= {}).add(m.objeto);
  }
  // Descartar calentamiento (solo grupos de la app, no k6 ni arranques).
  if (descartar > 0) {
    for (final k in grupos.keys.toList()) {
      if (k.startsWith('backend_k6|') || k.startsWith('arranque_android|')) {
        continue;
      }
      final v = grupos[k]!;
      grupos[k] = v.length > descartar ? v.sublist(descartar) : <double>[];
    }
  }
  grupos.removeWhere((_, v) => v.isEmpty);
  // Agregado "(todos)" solo cuando, para una misma condición, el escenario
  // tiene más de un objeto (p. ej., varias danzas o varios endpoints).
  final objetosPorEscCond = <String, Set<String>>{};
  for (final k in grupos.keys) {
    final p = k.split('|');
    (objetosPorEscCond['${p[0]}|${p[2]}'] ??= {}).add(p[1]);
  }
  for (final e in grupos.entries) {
    final p = e.key.split('|');
    if ((objetosPorEscCond['${p[0]}|${p[2]}']?.length ?? 0) < 2) continue;
    (porEscenarioCond['${p[0]}|(todos)|${p[2]}'] ??= []).addAll(e.value);
  }

  final filas = <Estadisticos>[];
  final ordenEsc = [..._nombres.keys];
  int rank(String esc) {
    final i = ordenEsc.indexOf(esc);
    return i < 0 ? 999 : i;
  }

  final claves = grupos.keys.toList()
    ..sort((a, b) {
      final pa = a.split('|'), pb = b.split('|');
      final r = rank(pa[0]).compareTo(rank(pb[0]));
      if (r != 0) return r;
      final c = pa[2].compareTo(pb[2]);
      return c != 0 ? c : pa[1].compareTo(pb[1]);
    });
  String? escAnterior;
  for (final k in claves) {
    final p = k.split('|');
    // Fila agregada "(todos)" cuando un escenario tiene varios objetos.
    if (p[0] != escAnterior) {
      escAnterior = p[0];
      {
        final conds = porEscenarioCond.keys
            .where((x) => x.startsWith('${p[0]}|(todos)|'))
            .toList()
          ..sort();
        for (final kc in conds) {
          final pc = kc.split('|');
          filas.add(Estadisticos(pc[0], pc[1], pc[2], porEscenarioCond[kc]!));
        }
      }
    }
    filas.add(Estadisticos(p[0], p[1], p[2], grupos[k]!));
  }

  // ── Consola ───────────────────────────────────────────────────────────
  print('');
  print('ESTADÍSTICOS DESCRIPTIVOS (tiempos en ms)');
  if (lec.dispositivos.isNotEmpty) {
    print('Dispositivo(s): ${lec.dispositivos.join(' | ')}');
  }
  print('Archivos: ${archivos.join(', ')}'
      '${descartar > 0 ? '  |  descartadas $descartar por grupo' : ''}');
  final cab = [
    _pad('Escenario', 38), _pad('Objeto', 26), _pad('Cond.', 9),
    _padL('n', 4), _padL('Media', 9), _padL('Mediana', 9), _padL('DE', 8),
    _padL('Mín', 8), _padL('Máx', 9), _padL('P95', 9), _padL('IC95% inf', 10),
    _padL('IC95% sup', 10), '  Valoración',
  ].join(' ');
  print(cab);
  print('-' * cab.length);
  for (final s in filas) {
    print([
      _pad(_nombre(s.escenario), 38), _pad(s.objeto, 26), _pad(s.condicion, 9),
      _padL('${s.n}', 4), _padL(_fmt(s.media), 9), _padL(_fmt(s.mediana), 9),
      _padL(_fmt(s.de), 8), _padL(_fmt(s.min), 8), _padL(_fmt(s.max), 9),
      _padL(_fmt(s.p95), 9), _padL(_fmt(s.icInf), 10), _padL(_fmt(s.icSup), 10),
      '  ${s.valoracion}',
    ].join(' '));
  }
  final pequenas = filas.where((s) => s.n < 30).length;
  if (pequenas > 0) {
    print('\nAviso: $pequenas grupo(s) tienen n < 30; '
        'conviene repetir más mediciones.');
  }

  print('\nOPERACIONES Y ERRORES');
  for (final e in okErr.entries.toList()
    ..sort((a, b) => rank(a.key).compareTo(rank(b.key)))) {
    final total = e.value[0] + e.value[1];
    final tasa = total == 0 ? 0 : 100.0 * e.value[0] / total;
    print('${_pad(_nombre(e.key), 38)} ok=${_padL('${e.value[0]}', 5)} '
        'error=${_padL('${e.value[1]}', 4)}  éxito=${tasa.toStringAsFixed(1)} %');
  }
  final sesiones = lec.eventos['sesion_inicio'] ?? 0;
  print('Sesiones de la app iniciadas: $sesiones');
  for (final e in lec.eventos.entries.where((e) => e.key.startsWith('error'))) {
    print('Eventos ${e.key}: ${e.value}');
  }

  // ── CSV resumen ───────────────────────────────────────────────────────
  if (resumenCsv != null) {
    final sb = StringBuffer(
        'escenario,objeto,condicion,n,media_ms,mediana_ms,de_ms,min_ms,max_ms,'
        'p95_ms,ic95_inf_ms,ic95_sup_ms,valoracion\n');
    for (final s in filas) {
      sb.writeln([
        s.escenario, s.objeto, s.condicion, s.n, s.media, s.mediana, s.de,
        s.min, s.max, s.p95, s.icInf, s.icSup, s.valoracion,
      ].map((x) => x is double ? x.toStringAsFixed(3) : '$x').join(','));
    }
    File(resumenCsv).writeAsStringSync(sb.toString());
    print('\nResumen CSV: $resumenCsv');
  }

  // ── LaTeX ─────────────────────────────────────────────────────────────
  if (latex != null) {
    final sb = StringBuffer()
      ..writeln('% Generado por tool/bench/bench_stats.dart - no editar a mano.')
      ..writeln('% Archivos: '
          '${archivos.map((a) => a.split(RegExp(r'[\\/]')).last).join(', ')}')
      ..writeln(r'\begin{table}[H]')
      ..writeln(r'	\centering')
      ..writeln(r'	\caption{Estadísticos descriptivos de los tiempos medidos (ms)}')
      ..writeln(r'	\label{tab:estadisticosDesempeno}')
      ..writeln(r'	\scriptsize')
      ..writeln(r'	\setlength{\tabcolsep}{3pt}')
      ..writeln(r'	\begin{tabularx}{\textwidth}{L>{\raggedright\arraybackslash}p{2.3cm}l'
          r'rrrrrrl}')
      ..writeln(r'		\toprule')
      ..writeln(r'		\textbf{Indicador} & \textbf{Objeto} & \textbf{Cond.} & '
          r'\textbf{n} & \textbf{Media} & \textbf{Mediana} & \textbf{DE} & '
          r'\textbf{P95} & \textbf{IC 95\,\%} & \textbf{Valoración} \\')
      ..writeln(r'		\midrule');
    String? previo;
    for (final s in filas) {
      if (previo != null && previo != s.escenario) {
        sb.writeln(r'		\midrule');
      }
      final ind = previo == s.escenario ? '' : _tex(_nombre(s.escenario));
      previo = s.escenario;
      sb.writeln('		$ind & ${_tex(s.objeto)} & ${_tex(s.condicion)} & '
          '${s.n} & ${_fmt(s.media)} & ${_fmt(s.mediana)} & ${_fmt(s.de)} & '
          '${_fmt(s.p95)} & ${_fmt(s.icInf)}--${_fmt(s.icSup)} & '
          '${s.valoracion} \\\\');
    }
    sb
      ..writeln(r'		\bottomrule')
      ..writeln(r'	\end{tabularx}')
      ..writeln(r'	\nota{Elaboración propia a partir del registro de mediciones '
          r'(Anexo~\ref{anx:ficha}). DE: desviación estándar muestral; P95: '
          r'percentil 95; IC 95\,\%: intervalo de confianza de la media '
          r'(\textit{t} de Student). Valoración según la '
          r'Tabla~\ref{tab:criteriosNielsen}.'
          '${descartar > 0 ? ' Se descartaron las $descartar primeras mediciones de cada grupo.' : ''}'
          r'}')
      ..writeln(r'\end{table}')
      ..writeln()
      ..writeln(r'\begin{table}[H]')
      ..writeln(r'	\centering')
      ..writeln(r'	\caption{Operaciones registradas y errores}')
      ..writeln(r'	\label{tab:operacionesErrores}')
      ..writeln(r'	\small')
      ..writeln(r'	\begin{tabularx}{\textwidth}{Lrrr}')
      ..writeln(r'		\toprule')
      ..writeln(r'		\textbf{Operación} & \textbf{Exitosas} & \textbf{Con error} & '
          r'\textbf{Tasa de éxito} \\')
      ..writeln(r'		\midrule');
    for (final e in okErr.entries.toList()
      ..sort((a, b) => rank(a.key).compareTo(rank(b.key)))) {
      final total = e.value[0] + e.value[1];
      final tasa = total == 0 ? 0 : 100.0 * e.value[0] / total;
      sb.writeln('		${_tex(_nombre(e.key))} & ${e.value[0]} & ${e.value[1]} & '
          '${tasa.toStringAsFixed(1)}\\,\\% \\\\');
    }
    final errNoCap = lec.eventos['error_no_capturado'] ?? 0;
    final errFlutter = lec.eventos['error_flutter'] ?? 0;
    sb
      ..writeln(r'		\midrule')
      ..writeln('		Sesiones de la app iniciadas & \\multicolumn{3}{l}{$sesiones} \\\\')
      ..writeln('		Errores no controlados registrados & '
          '\\multicolumn{3}{l}{${errNoCap + errFlutter}} \\\\')
      ..writeln(r'		\bottomrule')
      ..writeln(r'	\end{tabularx}')
      ..writeln(r'	\nota{Elaboración propia. Los cierres inesperados nativos y las '
          r'aplicaciones sin respuesta se obtienen de la prueba con Monkey.}')
      ..writeln(r'\end{table}');
    File(latex).writeAsStringSync(sb.toString());
    print('Tablas LaTeX: $latex');
  }
}
