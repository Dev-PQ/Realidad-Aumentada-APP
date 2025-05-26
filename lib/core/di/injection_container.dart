import 'package:get_it/get_it.dart';
import 'package:realidadaumentada_geoloca_app/features/danzas/data/data_sources/danza_remote_data_source.dart';
import 'package:realidadaumentada_geoloca_app/features/danzas/presentation/bloc/danza_bloc.dart';

final sl = GetIt.instance; // 🔥 Contenedor de dependencias

Future<void> init() async {
  // 📌 DataSource
  sl.registerLazySingleton<DanzaRemoteDataSource>(
      () => DanzaRemoteDataSourceImpl(sl()));

  // 📌 BLoC
  sl.registerFactory(() => DanzaBloc(sl()));
}
