import 'package:equatable/equatable.dart';

abstract class DanceEvent extends Equatable {
  const DanceEvent();
  @override
  List<Object?> get props => [];
}

class LoadDances extends DanceEvent {
  const LoadDances();
}

class SearchDances extends DanceEvent {
  final String query;
  const SearchDances(this.query);
  @override
  List<Object?> get props => [query];
}

class FilterByCategory extends DanceEvent {
  final String? categoria; // null = todas
  const FilterByCategory(this.categoria);
  @override
  List<Object?> get props => [categoria];
}
