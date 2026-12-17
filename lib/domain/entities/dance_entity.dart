import 'package:equatable/equatable.dart';
import 'package:latlong2/latlong.dart';

class DanceEntity extends Equatable {
  final String id;
  final String name;
  final String alternativeName;
  final String description;
  final String vestimenta;
  final String origenes;
  /// Punto de exhibición RA (Plaza de Armas del Cusco).
  final LatLng location;
  /// Nombre del lugar de origen de la danza.
  final String locationName;
  /// Coordenadas del lugar de origen (null si el servicio no las trae).
  final LatLng? originLocation;
  final List<String> imageUrls;
  final String arModelPath;
  final String? iosArModelPath;
  /// Ruta a la grabación de audioguía en quechua (assets/audio/*.mp3).
  /// Null o archivo ausente ⇒ la UI debe mostrar "próximamente".
  final String? audioQuPath;
  /// Ruta a la música/sonido tradicional de la danza (assets/audio/*.mp3),
  /// reproducida en loop durante la visualización en RA.
  final String? musicPath;
  final String distrito;
  final String categoria;
  /// Número de resolución directoral del Ministerio de Cultura / INC
  /// Ej: 'R.D.N. N° 1024/INC' — vacío si no aplica
  final String resolucion;

  const DanceEntity({
    required this.id,
    required this.name,
    required this.alternativeName,
    required this.description,
    required this.vestimenta,
    required this.origenes,
    required this.location,
    required this.locationName,
    this.originLocation,
    required this.imageUrls,
    required this.arModelPath,
    this.iosArModelPath,
    this.audioQuPath,
    this.musicPath,
    required this.distrito,
    required this.categoria,
    this.resolucion = '',
  });

  String get displayName =>
      alternativeName.isNotEmpty ? '$name ($alternativeName)' : name;

  bool get isPatrimonioCultural => resolucion.isNotEmpty;

  @override
  List<Object?> get props => [id, name, alternativeName, distrito, categoria];
}
