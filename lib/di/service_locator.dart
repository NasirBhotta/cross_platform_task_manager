import 'package:get_it/get_it.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../services/firebase_service.dart';
import '../services/notification_service.dart';
import '../services/storage_service.dart';
import '../services/sync_service.dart';
import '../repositories/auth_repository.dart';
import '../repositories/task_repository.dart';
import '../repositories/local_task_repository.dart';
import '../blocs/auth/auth_bloc.dart';
import '../blocs/tasks/task_bloc.dart';

final GetIt serviceLocator = GetIt.instance;

Future<void> setupServiceLocator() async {
  // Core services
  serviceLocator.registerLazySingleton<FirebaseService>(() => FirebaseService());
  serviceLocator.registerLazySingleton<NotificationService>(() => NotificationService());
  serviceLocator.registerLazySingleton<StorageService>(() => StorageService());
  serviceLocator.registerLazySingleton<LocalTaskRepository>(() => LocalTaskRepository());

  // Repositories
  serviceLocator.registerLazySingleton<AuthRepository>(() => FirebaseAuthRepository());
  serviceLocator.registerLazySingleton<TaskRepository>(() => FirebaseTaskRepository());

  // Sync service depends on repos
  serviceLocator.registerLazySingleton<SyncService>(() => SyncService(
        localRepo: serviceLocator<LocalTaskRepository>(),
        remoteRepo: serviceLocator<TaskRepository>(),
      ));

  // Blocs
  serviceLocator.registerFactory<AuthBloc>(() => AuthBloc(
        authRepository: serviceLocator<AuthRepository>(),
      ));
  serviceLocator.registerFactory<TaskBloc>(() => TaskBloc(
        taskRepository: serviceLocator<TaskRepository>(),
        localTaskRepository: serviceLocator<LocalTaskRepository>(),
        syncService: serviceLocator<SyncService>(),
      ));
}