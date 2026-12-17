import '../entities/dance_entity.dart';
import '../repositories/dance_repository.dart';

class FilterDancesUseCase {
  final DanceRepository _repository;
  const FilterDancesUseCase(this._repository);

  Future<List<DanceEntity>> call({String query = '', String? categoria}) =>
      _repository.filterDances(query: query, categoria: categoria);
}
