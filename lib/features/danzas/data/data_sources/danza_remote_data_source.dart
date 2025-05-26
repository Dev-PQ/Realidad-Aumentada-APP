import 'package:dio/dio.dart';
import 'package:realidadaumentada_geoloca_app/core/network/api_client.dart';

abstract class DanzaRemoteDataSource {
  Future<List<dynamic>> obtenerDanzas();
}

class DanzaRemoteDataSourceImpl implements DanzaRemoteDataSource {
  final ApiClient apiClient;

  DanzaRemoteDataSourceImpl(this.apiClient);

  @override
  Future<List<dynamic>> obtenerDanzas() async {
    try {
      final response = await apiClient.getRequest('danzas');
      return response.data; // Retorna la lista de danzas
    } catch (e) {
      throw Exception('Error al obtener las danzas');
    }
  }
}
