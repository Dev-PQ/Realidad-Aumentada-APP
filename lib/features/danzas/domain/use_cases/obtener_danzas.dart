import '../entities/danza.dart';
import '../repositories/danza_repository.dart';

class ObtenerDanzas {
  final DanzaRepository repository;

  ObtenerDanzas(this.repository);

  Future<List<Danza>> call() async {
    return await repository.obtenerDanzas();
  }
}
