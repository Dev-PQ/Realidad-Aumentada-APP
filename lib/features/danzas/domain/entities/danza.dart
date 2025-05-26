class Danza {
  final String id;
  final String nombre;
  final String categoria;
  final String descripcion;
  final String? historia;
  final String imagenUrl;
  final String? urlDanza;

  Danza({
    required this.id,
    required this.nombre,
    required this.categoria,
    required this.descripcion,
    this.historia,
    required this.imagenUrl,
    this.urlDanza,
  });
}
