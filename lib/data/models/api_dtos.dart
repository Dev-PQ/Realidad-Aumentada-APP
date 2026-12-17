/// DTOs de transporte para el servicio `Danzas_RA_GE.WebApi`.
///
/// Reflejan 1:1 el JSON camelCase que devuelven los endpoints `.../Listar`
/// (esquemas `CDanza`, `CUbicacion`, `CMultimedia`, `CCategoria`, `CDistrito`
/// del Swagger). El ensamblado a `DanceModel` — unir por ID, resolver nombres
/// y multimedia — ocurre en `DanceRemoteDataSourceImpl`.
library;

String _str(Object? v) => v?.toString() ?? '';
double _dbl(Object? v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0.0;
int? _intOrNull(Object? v) => v is num ? v.toInt() : int.tryParse('$v');

/// `GET /api/Danza/Listar`
class CDanza {
  final String danzaID;
  final String nombre;
  final String descripcion;
  final String historia;
  final String categoriaID;
  final String nombreAlternativo;
  final String vestimenta;
  final int? distritoID;
  final String resolucion;
  final String estado;

  const CDanza({
    required this.danzaID,
    required this.nombre,
    required this.descripcion,
    required this.historia,
    required this.categoriaID,
    required this.nombreAlternativo,
    required this.vestimenta,
    required this.distritoID,
    required this.resolucion,
    required this.estado,
  });

  factory CDanza.fromJson(Map<String, dynamic> j) => CDanza(
        danzaID: _str(j['danzaID']),
        nombre: _str(j['nombre']),
        descripcion: _str(j['descripcion']),
        historia: _str(j['historia']),
        categoriaID: _str(j['categoriaID']),
        nombreAlternativo: _str(j['nombreAlternativo']),
        vestimenta: _str(j['vestimenta']),
        distritoID: _intOrNull(j['distritoID']),
        resolucion: _str(j['resolucion']),
        estado: _str(j['estado']),
      );

  bool get activo => estado.toUpperCase() == 'A';
}

/// `GET /api/Ubicacion/Listar`
class CUbicacion {
  final String ubicacionID;
  final String danzaID;
  final double latitud;
  final double longitud;
  final String direccion;

  const CUbicacion({
    required this.ubicacionID,
    required this.danzaID,
    required this.latitud,
    required this.longitud,
    required this.direccion,
  });

  factory CUbicacion.fromJson(Map<String, dynamic> j) => CUbicacion(
        ubicacionID: _str(j['ubicacionID']),
        danzaID: _str(j['danzaID']),
        latitud: _dbl(j['latitud']),
        longitud: _dbl(j['longitud']),
        direccion: _str(j['direccion']),
      );
}

/// `GET /api/Multimedia/Listar`
class CMultimedia {
  final int multimediaID;
  final String danzaID;
  final String tipo;
  final String url;
  final bool binArchivoDanza;
  final String descripcion;
  final int orden;

  const CMultimedia({
    required this.multimediaID,
    required this.danzaID,
    required this.tipo,
    required this.url,
    required this.binArchivoDanza,
    required this.descripcion,
    required this.orden,
  });

  factory CMultimedia.fromJson(Map<String, dynamic> j) => CMultimedia(
        multimediaID: _intOrNull(j['multimediaID']) ?? 0,
        danzaID: _str(j['danzaID']),
        tipo: _str(j['tipo']),
        url: _str(j['url']),
        binArchivoDanza: j['binArchivoDanza'] == true,
        descripcion: _str(j['descripcion']),
        orden: _intOrNull(j['orden']) ?? 0,
      );

  /// `tipo` no es fiable (hay filas con un `.mp3` marcado como `Modelo3D`),
  /// así que la clasificación real usa la extensión de [url].
  String get extension {
    final dot = url.lastIndexOf('.');
    return dot == -1 ? '' : url.substring(dot + 1).toLowerCase();
  }

  bool get esImagen =>
      const {'jpg', 'jpeg', 'png', 'webp', 'gif'}.contains(extension);
  bool get esModelo => const {'glb', 'gltf'}.contains(extension);
  bool get esAudio =>
      const {'mp3', 'wav', 'm4a', 'aac', 'ogg'}.contains(extension);
}

/// `GET /api/Categoria/Listar`
class CCategoria {
  final String categoriaID;
  final String nombre;
  final String descripcion;

  const CCategoria({
    required this.categoriaID,
    required this.nombre,
    required this.descripcion,
  });

  factory CCategoria.fromJson(Map<String, dynamic> j) => CCategoria(
        categoriaID: _str(j['categoriaID']),
        nombre: _str(j['nombre']),
        descripcion: _str(j['descripcion']),
      );
}

/// `GET /api/Distrito/Listar`
class CDistrito {
  final int distritoID;
  final int provinciaID;
  final String nombre;

  const CDistrito({
    required this.distritoID,
    required this.provinciaID,
    required this.nombre,
  });

  factory CDistrito.fromJson(Map<String, dynamic> j) => CDistrito(
        distritoID: _intOrNull(j['distritoID']) ?? 0,
        provinciaID: _intOrNull(j['provinciaID']) ?? 0,
        nombre: _str(j['nombre']),
      );
}
