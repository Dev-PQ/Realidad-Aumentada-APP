import 'package:equatable/equatable.dart';

abstract class DanzaState extends Equatable {
  @override
  List<Object> get props => [];
}

// 📌 Estado inicial
class DanzaInitial extends DanzaState {}

// 📌 Estado de carga
class DanzaLoading extends DanzaState {}

// 📌 Estado con éxito
class DanzaLoaded extends DanzaState {
  final List<dynamic> danzas;

  DanzaLoaded(this.danzas);

  @override
  List<Object> get props => [danzas];
}

// 📌 Estado de error
class DanzaError extends DanzaState {
  final String message;

  DanzaError(this.message);

  @override
  List<Object> get props => [message];
}
