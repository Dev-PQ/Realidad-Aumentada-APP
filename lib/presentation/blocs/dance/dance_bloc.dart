import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../domain/usecases/get_all_dances_usecase.dart';
import '../../../domain/usecases/filter_dances_usecase.dart';
import 'dance_event.dart';
import 'dance_state.dart';

class DanceBloc extends Bloc<DanceEvent, DanceState> {
  final GetAllDancesUseCase getAllDances;
  final FilterDancesUseCase filterDances;

  DanceBloc({
    required this.getAllDances,
    required this.filterDances,
  }) : super(const DanceInitial()) {
    on<LoadDances>(_onLoad);
    on<SearchDances>(_onSearch);
    on<FilterByCategory>(_onFilterCategory);
  }

  Future<void> _onLoad(LoadDances event, Emitter<DanceState> emit) async {
    emit(const DanceLoading());
    try {
      final all = await getAllDances();
      final categories = all.map((d) => d.categoria).toSet().toList();
      emit(DanceLoaded(
        dances: all,
        filtered: all,
        categories: categories,
      ));
    } catch (e) {
      emit(DanceError(e.toString()));
    }
  }

  Future<void> _onSearch(SearchDances event, Emitter<DanceState> emit) async {
    final current = state;
    if (current is! DanceLoaded) return;
    final filtered = await filterDances(
      query: event.query,
      categoria: current.categoria,
    );
    emit(current.copyWith(query: event.query, filtered: filtered));
  }

  Future<void> _onFilterCategory(
      FilterByCategory event, Emitter<DanceState> emit) async {
    final current = state;
    if (current is! DanceLoaded) return;
    final filtered = await filterDances(
      query: current.query,
      categoria: event.categoria,
    );
    emit(current.copyWith(categoria: event.categoria, filtered: filtered));
  }
}
