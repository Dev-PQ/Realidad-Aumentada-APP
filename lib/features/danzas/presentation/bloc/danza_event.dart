import 'package:equatable/equatable.dart';

abstract class DanzaEvent extends Equatable {
  @override
  List<Object> get props => [];
}

// 📌 Evento para cargar danzas
class ObtenerDanzas extends DanzaEvent {}
