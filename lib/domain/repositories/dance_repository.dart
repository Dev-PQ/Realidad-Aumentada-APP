import '../entities/dance_entity.dart';

abstract class DanceRepository {
  Future<List<DanceEntity>> getAllDances();
  Future<DanceEntity?> getDanceById(String id);
  Future<List<DanceEntity>> filterDances({String query, String? categoria});
  Future<List<String>> getCategories();

  /// Deja la app lista para usarse. Con catálogo guardado en disco, retorna
  /// al instante y refresca/descarga en segundo plano. En la primera
  /// ejecución espera el catálogo y la primera imagen de cada danza (el resto
  /// baja en segundo plano). Lanza si no hay catálogo ni red.
  Future<void> preloadAll({void Function(double progress)? onProgress});

  /// Ruta usable del modelo 3D de la danza: el archivo descargado del servicio
  /// (en caché), o su URL si la descarga falló.
  Future<String> resolveArModel(String danceId);

  /// Idem para el audio (narración quechua / música) de la danza.
  Future<String> resolveAudio(String danceId);
}
