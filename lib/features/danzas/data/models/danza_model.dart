import '../../domain/entities/danza.dart';

class DanzaModel extends Danza {
  DanzaModel({
    required String id,
    required String nombre,
    required String categoria,
    required String descripcion,
    String? historia,
    required String imagenUrl,
    String? urlDanza,
  }) : super(
          id: id,
          nombre: nombre,
          categoria: categoria,
          descripcion: descripcion,
          historia: historia,
          imagenUrl: imagenUrl,
          urlDanza: urlDanza,
        );

  factory DanzaModel.fromJson(Map<String, dynamic> json) {
    return DanzaModel(
      id: json['id'],
      nombre: json['nombre'],
      categoria: json['categoria'],
      descripcion: json['descripcion'],
      historia: json['historia'],
      imagenUrl: json['imagenUrl'],
      urlDanza: json['urlDanza'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nombre': nombre,
      'categoria': categoria,
      'descripcion': descripcion,
      'historia': historia,
      'imagenUrl': imagenUrl,
      'urlDanza': urlDanza,
    };
  }
}
