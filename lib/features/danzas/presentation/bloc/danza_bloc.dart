import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/danza.dart';
import '../../domain/use_cases/obtener_danzas.dart';

class DanzaBloc extends Cubit<List<Danza>> {
  final ObtenerDanzas obtenerDanzas;

  DanzaBloc({required this.obtenerDanzas}) : super([]);

  Future<void> cargarDanzas() async {
    final danzas = await obtenerDanzas();
    emit(danzas);
  }
}
