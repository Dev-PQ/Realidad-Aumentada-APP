import 'package:flutter_test/flutter_test.dart';
import 'package:realidadaumentada_geoloca_app/core/location/location_service.dart';
import 'package:mockito/mockito.dart';
import 'package:geolocator/geolocator.dart';

// Mock de Geolocator
class MockGeolocator extends Mock implements GeolocatorPlatform {}

void main() {
  test('Debería obtener la ubicación actual correctamente', () async {
    final locationService = LocationService();
    final position = await locationService.getCurrentLocation();

    expect(position, isA<Position>());
  });

  test('Debería retornar null si el permiso es denegado', () async {
    final locationService = LocationService();
    when(Geolocator.checkPermission())
        .thenAnswer((_) async => LocationPermission.denied);

    final position = await locationService.getCurrentLocation();
    expect(position, isNull);
  });
}
