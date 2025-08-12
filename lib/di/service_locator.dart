import 'package:get_it/get_it.dart';
import '../blocs/auth/auth_bloc.dart';
import '../blocs/tasks/task_bloc.dart';
import '../repositories/auth_repository.dart';
import '../repositories/local_task_repository.dart';
import '../repositories/task_repository.dart';
import '../services/firebase_service.dart';
import '../services/notification_service.dart';
import '../services/storage_service.dart';
import '../services/sync_service.dart';

final GetIt serviceLocator = GetIt.instance;

Future<void> setupServiceLocator() async {
  // Core services
  serviceLocator
    ..registerLazySingleton<FirebaseService>(() => FirebaseService())
    ..registerLazySingleton<NotificationService>(() => NotificationService())
    ..registerLazySingleton<StorageService>(() => StorageService())
    ..registerLazySingleton<LocalTaskRepository>(() => LocalTaskRepository())
    // Repositories
    ..registerLazySingleton<AuthRepository>(() => FirebaseAuthRepository())
    ..registerLazySingleton<TaskRepository>(() => FirebaseTaskRepository())
    // Sync service depends on repos
    ..registerLazySingleton<SyncService>(
      () => SyncService(
        localRepo: serviceLocator<LocalTaskRepository>(),
        remoteRepo: serviceLocator<TaskRepository>(),
      ),
    )
    // Blocs
    ..registerFactory<AuthBloc>(
      () => AuthBloc(authRepository: serviceLocator<AuthRepository>()),
    )
    ..registerFactory<TaskBloc>(
      () => TaskBloc(
        taskRepository: serviceLocator<TaskRepository>(),
        localTaskRepository: serviceLocator<LocalTaskRepository>(),
        syncService: serviceLocator<SyncService>(),
      ),
    );
}
