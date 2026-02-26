import 'package:get_it/get_it.dart';
import 'data/datasources/local/database.dart';
import 'data/datasources/remote/remote_api.dart';
import 'data/repositories/todo_repository_impl.dart';
import 'domain/repositories/todo_repository.dart';

final sl = GetIt.instance;

Future<void> init() async {
  // Database
  sl.registerLazySingleton(() => AppDatabase());

  // Data sources
  sl.registerLazySingleton(() => RemoteApi());

  // Repository
  sl.registerLazySingleton<TodoRepository>(
    () => TodoRepositoryImpl(localDb: sl(), remoteApi: sl()),
  );
}
