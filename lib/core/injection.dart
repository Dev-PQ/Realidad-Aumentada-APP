import 'package:get_it/get_it.dart';
import 'package:realidadaumentada_geoloca_app/core/location/location_service.dart';
import 'package:realidadaumentada_geoloca_app/core/ar/ar_service.dart';

final locator = GetIt.instance;

void setupLocator() {
  locator.registerLazySingleton(() => LocationService());
  locator.registerLazySingleton(() => ARService());
}
