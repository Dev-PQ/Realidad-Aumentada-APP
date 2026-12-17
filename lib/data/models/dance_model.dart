import '../../domain/entities/dance_entity.dart';

class DanceModel extends DanceEntity {
  const DanceModel({
    required super.id,
    required super.name,
    required super.alternativeName,
    required super.description,
    required super.vestimenta,
    required super.origenes,
    required super.location,
    required super.locationName,
    super.originLocation,
    required super.imageUrls,
    required super.arModelPath,
    super.iosArModelPath,
    super.audioQuPath,
    super.musicPath,
    required super.distrito,
    required super.categoria,
    super.resolucion = '',
  });

  factory DanceModel.fromEntity(DanceEntity e) => DanceModel(
        id: e.id,
        name: e.name,
        alternativeName: e.alternativeName,
        description: e.description,
        vestimenta: e.vestimenta,
        origenes: e.origenes,
        location: e.location,
        locationName: e.locationName,
        originLocation: e.originLocation,
        imageUrls: e.imageUrls,
        arModelPath: e.arModelPath,
        iosArModelPath: e.iosArModelPath,
        audioQuPath: e.audioQuPath,
        musicPath: e.musicPath,
        distrito: e.distrito,
        categoria: e.categoria,
        resolucion: e.resolucion,
      );

  DanceEntity toEntity() => DanceEntity(
        id: id,
        name: name,
        alternativeName: alternativeName,
        description: description,
        vestimenta: vestimenta,
        origenes: origenes,
        location: location,
        locationName: locationName,
        originLocation: originLocation,
        imageUrls: imageUrls,
        arModelPath: arModelPath,
        iosArModelPath: iosArModelPath,
        audioQuPath: audioQuPath,
        musicPath: musicPath,
        distrito: distrito,
        categoria: categoria,
        resolucion: resolucion,
      );
}

// El ensamblado de `DanceModel` desde el servicio `Danzas_RA_GE.WebApi`
// (unir Danza + Ubicacion + Multimedia + Categoria + Distrito) vive en
// `data/datasources/dance_remote_datasource.dart`.
