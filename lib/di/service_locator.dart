// di/service_locator.dart
import 'package:get_it/get_it.dart';
import 'package:task_manager/services/notification_service.dart';

import '../blocs/auth/auth_bloc.dart';
import '../blocs/tasks/task_bloc.dart';
import '../repositories/auth_repository.dart';
import '../repositories/local_task_repository.dart';
import '../repositories/task_repository.dart';
import '../services/firebase_service.dart';
import '../services/preferences_service.dart';
import '../services/storage_service.dart';
import '../services/sync_service.dart';
import '../services/theme_service.dart';

final GetIt serviceLocator = GetIt.instance;

Future<void> setupServiceLocator() async {
  // Core services
  serviceLocator
    ..registerLazySingleton<FirebaseService>(() => FirebaseService())
    ..registerLazySingleton<EnhancedNotificationService>(
      () => EnhancedNotificationService(),
    )
    ..registerLazySingleton<StorageService>(() => StorageService())
    ..registerLazySingleton<LocalTaskRepository>(() => LocalTaskRepository())
    ..registerLazySingleton<ThemeService>(() => ThemeService())
    ..registerLazySingleton<PreferencesService>(() => PreferencesService())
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

  // Initialize notification service
  await serviceLocator<EnhancedNotificationService>().initialize();
}
