// ===== MAIN.DART - Complete Fix =====
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:provider/provider.dart';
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
import 'package:task_manager/services/theme_service.dart';
import 'package:task_manager/views/auth/login_page.dart';
import 'package:task_manager/views/home/task_list_page.dart';
import 'package:timezone/data/latest.dart' as tz;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize timezone data for notifications
  tz.initializeTimeZones();

  // Initialize Firebase
  await Firebase.initializeApp();

  // Initialize local storage
  await LocalTaskRepository().init();

  // Setup dependency injection and await initialization
  await setupServiceLocator();

  // Initialize services
  await GetIt.instance<EnhancedNotificationService>().initialize();
  await GetIt.instance<SyncService>().start();

  runApp(const TaskManagerApp());
}

class TaskManagerApp extends StatelessWidget {
  const TaskManagerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => GetIt.instance<ThemeService>(),
      child: Consumer<ThemeService>(
        builder: (context, themeService, child) {
          return MultiBlocProvider(
            providers: [
              BlocProvider<AuthBloc>(
                create:
                    (context) =>
                        GetIt.instance<AuthBloc>()..add(AuthCheckRequested()),
              ),
              BlocProvider<TaskBloc>(
                create: (context) => GetIt.instance<TaskBloc>(),
              ),
            ],
            child: MaterialApp(
              title: 'Task Manager',
              theme: ThemeService.lightTheme,
              darkTheme: ThemeService.darkTheme,
              themeMode: themeService.themeMode,
              onGenerateRoute: onGenerateRoute,
              initialRoute: AppRoutes.login,
              debugShowCheckedModeBanner: false,
            ),
          );
        },
      ),
    );
  }
}

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) {
        // Use post frame callback to ensure navigation happens after build
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;

          if (state is Unauthenticated) {
            // Clear sync user and tasks when unauthenticated
            GetIt.instance<SyncService>().clearCurrentUser();
            context.read<TaskBloc>().add(const ClearTasks());

            Navigator.of(
              context,
            ).pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
          }
        });
      },
      child: BlocBuilder<AuthBloc, AuthState>(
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

          // For unauthenticated state, show login
          return const LoginPage();
        },
      ),
    );
  }
}
