import '../../domain/entities/danza.dart';
import '../../domain/repositories/danza_repository.dart';
import '../data_sources/danza_remote_data_source.dart';

class DanzaRepositoryImpl implements DanzaRepository {
  final DanzaRemoteDataSource remoteDataSource;

  DanzaRepositoryImpl({required this.remoteDataSource});

  @override
  Future<List<Danza>> obtenerDanzas() async {
    return await remoteDataSource.getDanzas();
  }
}
