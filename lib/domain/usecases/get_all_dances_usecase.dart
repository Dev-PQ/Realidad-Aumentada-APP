import '../entities/dance_entity.dart';
import '../repositories/dance_repository.dart';

class GetAllDancesUseCase {
  final DanceRepository _repository;
  const GetAllDancesUseCase(this._repository);

  Future<List<DanceEntity>> call() => _repository.getAllDances();
}
