import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:task_manager/blocs/auth/auth_bloc.dart';
import 'package:task_manager/blocs/auth/auth_event.dart';
import 'package:task_manager/blocs/auth/auth_state.dart';
import 'package:task_manager/blocs/tasks/task_bloc.dart';
import 'package:task_manager/blocs/tasks/task_event.dart';
import 'package:task_manager/di/service_locator.dart';
import 'package:task_manager/repositories/local_task_repository.dart';
import 'package:task_manager/routes/app_router.dart';
import 'package:task_manager/services/notification_service.dart';
import 'package:task_manager/services/sync_service.dart';

import 'package:task_manager/views/auth/login_page.dart';
import 'package:task_manager/views/home/task_list_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp();
  await LocalTaskRepository().init();
  // Setup dependency injection and await initialization
  await setupServiceLocator();

  // Initialize NotificationService and SyncService
  await GetIt.instance<NotificationService>().initialize();
  await GetIt.instance<SyncService>().start();

  runApp(const TaskManagerApp());
}

class TaskManagerApp extends StatelessWidget {
  const TaskManagerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>(
          create:
              (context) =>
                  GetIt.instance<AuthBloc>()..add(AuthCheckRequested()),
        ),
        BlocProvider<TaskBloc>(create: (context) => GetIt.instance<TaskBloc>()),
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
        onGenerateRoute: onGenerateRoute,
        initialRoute: AppRoutes.login,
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
          // Load tasks for the authenticated user
          context.read<TaskBloc>().add(LoadTasks(state.uid));

          // Set SyncService user and trigger sync
          final syncService =
              GetIt.instance<SyncService>()
                ..setCurrentUser(state.uid)
                ..forceSyncCurrentUser();

          return const TaskListPage();
        }

        // Clear sync user and tasks when unauthenticated
        GetIt.instance<SyncService>().clearCurrentUser();
        context.read<TaskBloc>().add(const ClearTasks());
        return const LoginPage();
      },
    );
  }
}
