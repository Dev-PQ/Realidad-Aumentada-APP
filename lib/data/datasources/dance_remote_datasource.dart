import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/bench/bench.dart';
import '../../core/config/api_config.dart';
import '../models/api_dtos.dart';
import '../models/dance_model.dart';

abstract class DanceRemoteDataSource {
  Future<List<DanceModel>> getAllDances();

  /// Catálogo de la última consulta exitosa guardado en disco (o `null` si
  /// aún no hay). No usa la red.
  Future<List<DanceModel>?> getCachedDances();

  /// Descarga (bajo demanda) el modelo 3D de una danza a un archivo en caché
  /// y devuelve su URI `file://`. `null` si la danza no tiene modelo en el
  /// servicio o la descarga falla.
  Future<String?> downloadArModel(String danceId);

  /// Idem para el audio de la danza.
  Future<String?> downloadAudio(String danceId);
}

/// Consume el servicio `Danzas_RA_GE.WebApi` (.NET + SQL Server).
///
/// El modelo está normalizado en varios recursos, así que `getAllDances()`
/// pide en paralelo `Danza`, `Ubicacion`, `Multimedia`, `Categoria` y
/// `Distrito` (todos `/Listar`, sin auth) y los une en cliente por
/// `danzaID` / `categoriaID` / `distritoID`.
///
/// `getAllDances()` NO descarga binarios: arma las URLs de imagen
/// (`/api/Multimedia/Archivo/{id}`, que resuelve `cached_network_image`) y
/// deja el modelo 3D / audio como ruta al asset empaquetado. El `.glb` / audio
/// del servicio se traen recién con [downloadArModel] / [downloadAudio] cuando
/// la pantalla de la danza lo pide y el asset no está en el bundle.
///
/// Si `Danza/Listar` no responde (servidor caído, sin red, timeout), lanza y
/// el repositorio recurre a los datos locales estáticos.
class DanceRemoteDataSourceImpl implements DanceRemoteDataSource {
  final http.Client _client;
  DanceRemoteDataSourceImpl({http.Client? client})
      : _client = client ?? http.Client();

  static const Duration _listTimeout = Duration(seconds: 30);
  static const Duration _mediaTimeout = Duration(seconds: 20);

  /// Plaza de Armas del Cusco — punto de exhibición RA por defecto si la
  /// danza no trae ninguna ubicación.
  static const LatLng _plazaArmasCusco = LatLng(-13.5165, -71.9782);

  Directory? _mediaDir;

  /// Memoria de la sesión: archivos ya guardados (`nombre` → URI `file://`)
  /// y descargas en curso, para no repetir lecturas de disco ni requests.
  final Map<String, String> _resolved = {};
  final Map<String, Future<String?>> _inflight = {};

  /// Filas de `Multimedia` por `danzaID`, guardadas del último `getAllDances()`
  /// para poder resolver modelo/audio bajo demanda.
  final Map<String, List<CMultimedia>> _mediaByDance = {};

  @override
  Future<List<DanceModel>> getAllDances() async {
    debugPrint('[DIAG] API base = ${ApiConfig.baseUrl}');
    final responses = await Future.wait([
      _getList(ApiConfig.danzaListar()),
      _getList(ApiConfig.ubicacionListar()),
      _getList(ApiConfig.multimediaListar()),
      _getList(ApiConfig.categoriaListar()),
      _getList(ApiConfig.distritoListar()),
    ]);

    await _saveCatalog(responses);
    return _build(responses);
  }

  @override
  Future<List<DanceModel>?> getCachedDances() async {
    try {
      final file = await _catalogFile();
      if (!await file.exists()) return null;
      final decoded = jsonDecode(await file.readAsString());
      final responses = [
        for (final l in (decoded['d'] as List))
          (l as List).cast<Map<String, dynamic>>(),
      ];
      if (responses.length != 5) return null;
      final dances = _build(responses);
      return dances.isEmpty ? null : dances;
    } catch (_) {
      return null; // caché ilegible: se ignora y se consulta la red
    }
  }

  Future<File> _catalogFile() async {
    final base = await getApplicationSupportDirectory();
    return File('${base.path}/catalogo_cache.json');
  }

  Future<void> _saveCatalog(List<List<Map<String, dynamic>>> responses) async {
    try {
      final file = await _catalogFile();
      await file.writeAsString(jsonEncode({'v': 1, 'd': responses}),
          flush: true);
    } catch (_) {}
  }

  List<DanceModel> _build(List<List<Map<String, dynamic>>> responses) {
    final danzas = responses[0]
        .map(CDanza.fromJson)
        .where((d) => d.activo && d.danzaID.isNotEmpty)
        .toList();
    final categorias = {
      for (final c in responses[3].map(CCategoria.fromJson)) c.categoriaID: c,
    };
    final distritos = {
      for (final d in responses[4].map(CDistrito.fromJson)) d.distritoID: d,
    };

    final ubiPorDanza = <String, List<CUbicacion>>{};
    for (final u in responses[1].map(CUbicacion.fromJson)) {
      (ubiPorDanza[u.danzaID] ??= []).add(u);
    }
    _mediaByDance.clear();
    for (final m in responses[2].map(CMultimedia.fromJson)) {
      (_mediaByDance[m.danzaID] ??= []).add(m);
    }
    for (final list in _mediaByDance.values) {
      list.sort((a, b) => a.orden.compareTo(b.orden));
    }

    return [
      for (final d in danzas)
        _assemble(
          d,
          ubiPorDanza[d.danzaID] ?? const [],
          _mediaByDance[d.danzaID] ?? const [],
          categorias[d.categoriaID]?.nombre ?? '',
          d.distritoID == null ? '' : (distritos[d.distritoID]?.nombre ?? ''),
        ),
    ];
  }

  Future<List<Map<String, dynamic>>> _getList(Uri url) async {
    final sw = Stopwatch()..start();
    try {
      final res = await _client.get(url).timeout(_listTimeout);
      sw.stop();
      Bench.record('backend_dispositivo', url.path, sw.elapsed,
          ok: res.statusCode == 200,
          extra: 'HTTP ${res.statusCode}; ${res.bodyBytes.length} B');
      if (res.statusCode != 200) {
        throw Exception('GET $url → HTTP ${res.statusCode}');
      }
      final decoded = jsonDecode(utf8.decode(res.bodyBytes));
      if (decoded is! List) {
        throw Exception('GET $url → se esperaba una lista JSON');
      }
      return decoded.cast<Map<String, dynamic>>();
    } catch (e) {
      if (sw.isRunning) {
        // Falla de red o tiempo agotado (si el error ocurre después de la
        // respuesta, la medición ya quedó registrada arriba).
        sw.stop();
        Bench.record('backend_dispositivo', url.path, sw.elapsed,
            ok: false, extra: '${e.runtimeType}: $e');
      }
      rethrow;
    }
  }

  DanceModel _assemble(
    CDanza d,
    List<CUbicacion> ubicaciones,
    List<CMultimedia> media,
    String categoria,
    String distrito,
  ) {
    // ── Ubicación ────────────────────────────────────────────────────────
    // Cada danza tiene dos puntos activos en el mapa y en el escáner RA:
    // el punto de exhibición (dirección "Plaza de armas de cusco") y su lugar
    // de origen. Si el servicio no trae el punto de la plaza, se usa por
    // defecto la Plaza de Armas del Cusco; si no trae origen, la danza queda
    // solo con el punto de la plaza.
    CUbicacion? puntoRA;
    CUbicacion? origen;
    for (final u in ubicaciones) {
      if (u.direccion.toLowerCase().contains('plaza de armas de cusco')) {
        puntoRA ??= u;
      } else {
        origen ??= u;
      }
    }
    final location = puntoRA == null
        ? _plazaArmasCusco
        : LatLng(puntoRA.latitud, puntoRA.longitud);
    final locationName = origen?.direccion ?? 'Plaza de Armas del Cusco';
    final originLocation =
        origen == null ? null : LatLng(origen.latitud, origen.longitud);

    // ── Multimedia ───────────────────────────────────────────────────────
    // Imágenes: URL directa (lazy vía cached_network_image).
    // Modelo 3D / audio: ruta al asset empaquetado; se sustituye por la
    // versión del servicio solo si el asset no está en el bundle
    // (ver DanceRepositoryImpl.resolveArModel / resolveAudio).
    final imageUrls = [
      for (final m in media.where((m) => m.esImagen))
        ApiConfig.multimediaArchivo(m.multimediaID, width: 1080).toString(),
    ];

    final modelo = _firstWhereOrNull(media, (m) => m.esModelo);
    final audio = _firstWhereOrNull(media, (m) => m.esAudio);
    final audioUrl = audio == null
        ? null
        : ApiConfig.multimediaArchivo(audio.multimediaID).toString();

    return DanceModel(
      id: d.danzaID,
      name: d.nombre,
      alternativeName: d.nombreAlternativo,
      description: d.descripcion,
      vestimenta: d.vestimenta,
      origenes: d.historia,
      location: location,
      locationName: locationName,
      originLocation: originLocation,
      imageUrls: imageUrls,
      // URL del servicio; la copia local en caché se obtiene con
      // downloadArModel (la dispara el repositorio en la primera consulta).
      arModelPath: modelo == null
          ? ''
          : ApiConfig.multimediaArchivo(modelo.multimediaID).toString(),
      iosArModelPath: null,
      // El API expone un único audio por danza (archivo `*_qu.mp3`): sirve
      // como narración quechua y como música de fondo en la vista RA.
      audioQuPath: audioUrl,
      musicPath: audioUrl,
      distrito: distrito,
      categoria: categoria,
      resolucion: d.resolucion,
    );
  }

  @override
  Future<String?> downloadArModel(String danceId) => _downloadBinary(
        _firstWhereOrNull(_mediaByDance[danceId] ?? const [], (m) => m.esModelo),
        danceId,
        'glb',
      );

  @override
  Future<String?> downloadAudio(String danceId) {
    final row =
        _firstWhereOrNull(_mediaByDance[danceId] ?? const [], (m) => m.esAudio);
    return _downloadBinary(
      row,
      danceId,
      (row != null && row.extension.isNotEmpty) ? row.extension : 'mp3',
    );
  }

  /// Descarga los bytes de [remote] a un archivo en caché y devuelve su URI
  /// `file://`. `null` si no hay recurso, la respuesta no es 200, agota el
  /// tiempo o falla el disco.
  Future<String?> _downloadBinary(
    CMultimedia? remote,
    String danceId,
    String ext,
  ) {
    if (remote == null) return Future.value(null);
    final key = '${danceId}_${remote.multimediaID}.$ext';
    final done = _resolved[key];
    if (done != null) return Future.value(done);
    // Misma descarga en curso (prefetch + pantalla) → un solo request.
    return _inflight[key] ??= _fetchBinary(remote, key).then((uri) {
      _inflight.remove(key);
      if (uri != null) _resolved[key] = uri;
      return uri;
    });
  }

  Future<String?> _fetchBinary(CMultimedia remote, String fileName) async {
    try {
      final dir = await _ensureMediaDir();
      final file = File('${dir.path}/$fileName');
      if (await file.exists() && await file.length() > 0) {
        return Uri.file(file.path).toString();
      }
      final sw = Stopwatch()..start();
      final res = await _client
          .get(ApiConfig.multimediaArchivo(remote.multimediaID))
          .timeout(_mediaTimeout);
      sw.stop();
      Bench.record('descarga_multimedia', fileName, sw.elapsed,
          ok: res.statusCode == 200 && res.bodyBytes.isNotEmpty,
          extra: 'HTTP ${res.statusCode}; ${res.bodyBytes.length} B');
      if (res.statusCode != 200 || res.bodyBytes.isEmpty) return null;
      await file.writeAsBytes(res.bodyBytes, flush: true);
      return Uri.file(file.path).toString();
    } catch (_) {
      return null;
    }
  }

  Future<Directory> _ensureMediaDir() async {
    if (_mediaDir != null) return _mediaDir!;
    final base = await getApplicationCacheDirectory();
    final dir = Directory('${base.path}/danzas_media');
    if (!await dir.exists()) await dir.create(recursive: true);
    return _mediaDir = dir;
  }

  static T? _firstWhereOrNull<T>(Iterable<T> items, bool Function(T) test) {
    for (final item in items) {
      if (test(item)) return item;
    }
    return null;
  }
}
