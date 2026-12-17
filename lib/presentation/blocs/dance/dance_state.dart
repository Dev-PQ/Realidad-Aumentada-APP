import 'package:equatable/equatable.dart';
import '../../../domain/entities/dance_entity.dart';

abstract class DanceState extends Equatable {
  const DanceState();
  @override
  List<Object?> get props => [];
}

class DanceInitial extends DanceState {
  const DanceInitial();
}

class DanceLoading extends DanceState {
  const DanceLoading();
}

class DanceLoaded extends DanceState {
  final List<DanceEntity> dances;
  final List<DanceEntity> filtered;
  final String query;
  final String? categoria;
  final List<String> categories;

  const DanceLoaded({
    required this.dances,
    required this.filtered,
    this.query = '',
    this.categoria,
    required this.categories,
  });

  DanceLoaded copyWith({
    List<DanceEntity>? dances,
    List<DanceEntity>? filtered,
    String? query,
    Object? categoria = _sentinel,
    List<String>? categories,
  }) =>
      DanceLoaded(
        dances:     dances     ?? this.dances,
        filtered:   filtered   ?? this.filtered,
        query:      query      ?? this.query,
        categoria:  categoria == _sentinel ? this.categoria : categoria as String?,
        categories: categories ?? this.categories,
      );

  @override
  List<Object?> get props => [dances, filtered, query, categoria, categories];
}

class DanceError extends DanceState {
  final String message;
  const DanceError(this.message);
  @override
  List<Object?> get props => [message];
}

// Sentinel para distinguir null intencional de "no proporcionado"
const Object _sentinel = Object();
