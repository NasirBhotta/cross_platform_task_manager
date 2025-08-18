// lib/main.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:get_it/get_it.dart';

import 'routes/app_router.dart';
import 'blocs/auth/auth_bloc.dart';
import 'blocs/auth/auth_state.dart';
import 'blocs/tasks/task_bloc.dart';
import 'repositories/task_repository.dart';
import 'repositories/local_task_repository.dart';
import 'services/sync_service.dart';
import 'services/firebase_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp();

  // Setup dependency injection
  await _setupDependencies();

  runApp(const TaskManagerApp());
}

Future<void> _setupDependencies() async {
  final getIt = GetIt.instance;

  // Register Firebase Service
  getIt.registerLazySingleton<FirebaseService>(() => FirebaseService());

  // Register Local Repository
  getIt.registerLazySingleton<LocalTaskRepository>(() => LocalTaskRepository());
  await getIt<LocalTaskRepository>().init();

  // Register Remote Repository
  getIt.registerLazySingleton<TaskRepository>(() => FirebaseTaskRepository());

  // Register Sync Service
  getIt.registerLazySingleton<SyncService>(
    () => SyncService(
      remoteRepository: getIt<TaskRepository>(),
      localRepository: getIt<LocalTaskRepository>(),
    ),
  );
}

class TaskManagerApp extends StatelessWidget {
  const TaskManagerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>(
          create: (context) => AuthBloc()..add(CheckAuthStatus()),
        ),
        BlocProvider<TaskBloc>(
          create:
              (context) => TaskBloc(
                taskRepository: GetIt.instance<TaskRepository>(),
                localTaskRepository: GetIt.instance<LocalTaskRepository>(),
                syncService: GetIt.instance<SyncService>(),
              ),
        ),
      ],
      child: MaterialApp(
        title: 'Task Manager',
        theme: ThemeData(
          primarySwatch: Colors.blue,
          useMaterial3: true,
          appBarTheme: const AppBarTheme(centerTitle: true, elevation: 0),
          cardTheme: CardTheme(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          inputDecorationTheme: InputDecorationTheme(
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
          ),
        ),
        onGenerateRoute: AppRouter.generateRoute,
        home: const AuthWrapper(),
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        if (state is AuthLoading || state is AuthInitial) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (state is Authenticated) {
          // Start periodic sync for authenticated user
          GetIt.instance<SyncService>().startPeriodicSync(state.uid);
          return const TaskListPage();
        }

        return const LoginPage();
      },
    );
  }
}

// You'll also need these additional imports in your respective files:
// import '../pages/tasks/task_list_page.dart';
// import '../pages/auth/login_page.dart';
// import '../blocs/auth/auth_event.dart';
