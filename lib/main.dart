import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task_manager/blocs/auth/auth_state.dart';
import 'package:task_manager/views/auth/login_page.dart';
import 'package:task_manager/views/home/task_list_page.dart';
import 'di/service_locator.dart';
import 'services/firebase_service.dart';
import 'services/notification_service.dart';
import 'repositories/local_task_repository.dart';
import 'routes/app_router.dart';
import 'blocs/auth/auth_bloc.dart';
import 'blocs/auth/auth_event.dart';
import 'blocs/tasks/task_bloc.dart';
import 'services/sync_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await setupServiceLocator();
  await serviceLocator<FirebaseService>().initialize();
  await serviceLocator<NotificationService>().initialize();
  await serviceLocator<LocalTaskRepository>().init();

  runApp(const TaskManagerApp());
}

class TaskManagerApp extends StatelessWidget {
  const TaskManagerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>(
          create: (_) => serviceLocator<AuthBloc>()..add(AuthCheckRequested()),
        ),
        BlocProvider<TaskBloc>(
          create: (_) {
            final bloc = serviceLocator<TaskBloc>();
            // start sync service on app start
            serviceLocator.get<SyncService>().start();
            return bloc;
          },
        ),
      ],
      child: MaterialApp(
        title: 'TaskManager',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.blue),
        darkTheme: ThemeData.dark(useMaterial3: true),
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('en')],
        onGenerateRoute: onGenerateRoute,
        home: BlocBuilder<AuthBloc, AuthState>(
          builder: (context, state) {
            if (state is Authenticated) {
              return const TaskListPage();
            } else if (state is Unauthenticated) {
              return const LoginPage();
            }
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          },
        ),
      ),
    );
  }
}
