import 'dart:async';

import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import '../../core/bench/bench.dart';
import '../../domain/entities/dance_entity.dart';
import '../../domain/repositories/dance_repository.dart';
import '../datasources/dance_remote_datasource.dart';

class DanceRepositoryImpl implements DanceRepository {
  final DanceRemoteDataSource remoteDataSource;
  DanceRepositoryImpl({required this.remoteDataSource});

  List<DanceEntity>? _cache;
  Future<List<DanceEntity>>? _pending;

  /// Consulta la API (único origen de datos). El resultado se cachea en
  /// memoria; si la API falla o devuelve una lista vacía se lanza el error
  /// (sin respaldo local) y no se cachea, para reintentar en la próxima
  /// consulta. Las consultas concurrentes comparten la misma petición.
  ///
  /// En la primera consulta exitosa se descargan en segundo plano los
  /// modelos 3D y audios de todas las danzas (se guardan en disco y se
  /// recuerdan en memoria); las imágenes las cachea `cached_network_image`.
  ///
  /// Registra su duración con [Bench] (`catalogo_datos`: `remoto` o
  /// `cache_memoria`).
  Future<List<DanceEntity>> _loadAll() {
    final sw = Stopwatch()..start();
    final cached = _cache;
    if (cached != null) {
      sw.stop();
      Bench.record('catalogo_datos', 'cache_memoria', sw.elapsed,
          extra: '${cached.length} danzas');
      return Future.value(cached);
    }
    return _pending ??= _fetch().whenComplete(() => _pending = null);
  }

  /// [objeto] distingue en el registro la consulta que el usuario espera
  /// (`remoto`) de la actualización en segundo plano.
  Future<List<DanceEntity>> _fetch({String objeto = 'remoto'}) async {
    final sw = Stopwatch()..start();
    final remote = await remoteDataSource.getAllDances();
    if (remote.isEmpty) {
      throw Exception('El servicio no devolvió danzas');
    }
    final dances = remote.map((m) => m.toEntity()).toList();
    _cache = dances;
    sw.stop();
    Bench.record('catalogo_datos', objeto, sw.elapsed,
        extra: '${dances.length} danzas');
    return dances;
  }

  /// Arranque rápido:
  /// - Con catálogo en disco: lo carga al instante y retorna; en segundo
  ///   plano consulta el servicio, actualiza y completa la descarga.
  /// - Sin él (primera vez): espera el catálogo y la primera imagen de cada
  ///   danza; modelos, audios y demás imágenes bajan en segundo plano.
  /// Un archivo que falle se omite y se reintenta al pedirlo.
  /// [onProgress] recibe 0.0–1.0.
  @override
  Future<void> preloadAll({void Function(double progress)? onProgress}) async {
    onProgress?.call(0);
    final sw = Stopwatch()..start();
    final cached = await remoteDataSource.getCachedDances();
    if (cached != null) {
      _cache = cached.map((m) => m.toEntity()).toList();
      Bench.record('catalogo_datos', 'disco', sw.elapsed,
          extra: '${_cache!.length} danzas');
      onProgress?.call(1);
      unawaited(_refreshAndDownload());
      return;
    }

    final List<DanceEntity> dances;
    try {
      dances = await _loadAll();
    } catch (e) {
      Bench.record('catalogo_datos', 'precarga_bloqueante', sw.elapsed,
          ok: false, extra: '${e.runtimeType}');
      rethrow;
    }
    final criticas = <Future<void> Function()>[];
    final resto = <Future<void> Function()>[];
    for (final d in dances) {
      for (var i = 0; i < d.imageUrls.length; i++) {
        (i == 0 ? criticas : resto).add(() => _downloadImage(d.imageUrls[i]));
      }
    }
    await _runPool(criticas, onProgress);
    sw.stop();
    Bench.record('catalogo_datos', 'precarga_bloqueante', sw.elapsed,
        extra: '${criticas.length} archivos');
    onProgress?.call(1);
    unawaited(_runPool([...resto, ..._mediaTasks(dances)], null));
  }

  Future<void> _refreshAndDownload() async {
    try {
      final fresh = await _fetch(objeto: 'remoto_segundo_plano');
      await _runPool(_allTasks(fresh), null);
    } catch (_) {
      // Sin red: se sigue con el catálogo guardado.
      await _runPool(_allTasks(_cache ?? const []), null);
    }
  }

  List<Future<void> Function()> _allTasks(List<DanceEntity> dances) => [
        for (final d in dances)
          for (final u in d.imageUrls) () => _downloadImage(u),
        ..._mediaTasks(dances),
      ];

  List<Future<void> Function()> _mediaTasks(List<DanceEntity> dances) => [
        for (final d in dances) ...[
          if (d.arModelPath.isNotEmpty)
            () => remoteDataSource.downloadArModel(d.id).then<void>((_) {}),
          if (d.audioQuPath != null)
            () => remoteDataSource.downloadAudio(d.id).then<void>((_) {}),
        ],
      ];

  Future<void> _downloadImage(String url) => DefaultCacheManager()
      .downloadFile(url)
      .then<void>((_) {}).catchError((_) {});

  /// Ejecuta [tareas] con 8 descargas en paralelo; los fallos se ignoran.
  Future<void> _runPool(List<Future<void> Function()> tareas,
      void Function(double)? onProgress) async {
    final total = tareas.length;
    var hechas = 0;
    var siguiente = 0;
    Future<void> worker() async {
      while (siguiente < total) {
        final t = tareas[siguiente++];
        try {
          await t();
        } catch (_) {}
        hechas++;
        onProgress?.call(hechas / total);
      }
    }
    await Future.wait(List.generate(8, (_) => worker()));
  }

  @override
  Future<List<DanceEntity>> getAllDances() => _loadAll();

  @override
  Future<DanceEntity?> getDanceById(String id) async {
    final all = await _loadAll();
    try {
      return all.firstWhere((d) => d.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<DanceEntity>> filterDances(
      {String query = '', String? categoria}) async {
    final all = await _loadAll();
    return all.where((d) {
      final q = query.toLowerCase();
      final matchSearch = q.isEmpty ||
          d.name.toLowerCase().contains(q) ||
          d.alternativeName.toLowerCase().contains(q) ||
          d.locationName.toLowerCase().contains(q) ||
          d.distrito.toLowerCase().contains(q);
      final matchCat = categoria == null || d.categoria == categoria;
      return matchSearch && matchCat;
    }).toList();
  }

  @override
  Future<List<String>> getCategories() async {
    final all = await _loadAll();
    return all.map((d) => d.categoria).toSet().toList();
  }

  @override
  Future<String> resolveArModel(String danceId) async {
    final local = await remoteDataSource.downloadArModel(danceId);
    if (local != null) return local;
    // Sin copia local: se transmite directo desde el servicio.
    return (await getDanceById(danceId))?.arModelPath ?? '';
  }

  @override
  Future<String> resolveAudio(String danceId) async {
    final local = await remoteDataSource.downloadAudio(danceId);
    if (local != null) return local;
    return (await getDanceById(danceId))?.audioQuPath ?? '';
  }
}
