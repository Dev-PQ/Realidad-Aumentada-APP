import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;
import '../../data/datasources/auth_remote_datasource.dart';
import '../../data/datasources/dance_remote_datasource.dart';
import '../../data/repositories/dance_repository_impl.dart';
import '../../domain/repositories/dance_repository.dart';
import '../../domain/usecases/get_all_dances_usecase.dart';
import '../../domain/usecases/filter_dances_usecase.dart';
import '../../presentation/blocs/dance/dance_bloc.dart';

final GetIt sl = GetIt.instance;

void setupDependencies() {
  // ── Infraestructura ─────────────────────────────────────────────────────
  sl.registerLazySingleton<http.Client>(() => http.Client());

  // ── DataSources ──────────────────────────────────────────────────────────
  sl.registerLazySingleton<DanceRemoteDataSource>(
    () => DanceRemoteDataSourceImpl(client: sl()),
  );
  sl.registerLazySingleton<AuthRemoteDataSource>(
    () => AuthRemoteDataSource(client: sl()),
  );

  // ── Repositories ─────────────────────────────────────────────────────────
  sl.registerLazySingleton<DanceRepository>(
    () => DanceRepositoryImpl(
      remoteDataSource: sl(),
    ),
  );

  // ── Use Cases ────────────────────────────────────────────────────────────
  sl.registerLazySingleton(() => GetAllDancesUseCase(sl()));
  sl.registerLazySingleton(() => FilterDancesUseCase(sl()));

  // ── BLoCs (factory = nueva instancia por pantalla) ───────────────────────
  sl.registerFactory(
    () => DanceBloc(
      getAllDances:   sl(),
      filterDances:  sl(),
    ),
  );
}
