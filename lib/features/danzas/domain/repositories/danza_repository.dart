import '../entities/danza.dart';

abstract class DanzaRepository {
  Future<List<Danza>> obtenerDanzas();
}
