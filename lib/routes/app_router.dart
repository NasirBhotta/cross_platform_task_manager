import 'package:flutter/material.dart';

// Import the AuthWrapper from main.dart
import '../main.dart' show AuthWrapper;
import '../views/auth/login_page.dart';
import '../views/auth/reset_password_page.dart';
import '../views/auth/signup_page.dart';
import '../views/home/add_edit_task_page.dart';
import '../views/home/settings_page.dart';
import '../views/home/task_detail_page.dart';

class AppRoutes {
  static const String login = '/login';
  static const String signup = '/signup';
  static const String resetPassword = '/reset';
  static const String home = '/';
  static const String addEditTask = '/task/edit';
  static const String taskDetail = '/task/detail';
  static const String settings = '/settings';
}

Route<dynamic>? onGenerateRoute(RouteSettings settings) {
  switch (settings.name) {
    case AppRoutes.login:
      return MaterialPageRoute(builder: (_) => const LoginPage());
    case AppRoutes.signup:
      return MaterialPageRoute(builder: (_) => const SignupPage());
    case AppRoutes.resetPassword:
      return MaterialPageRoute(builder: (_) => const ResetPasswordPage());
    case AppRoutes.home:
      return MaterialPageRoute(builder: (_) => const AuthWrapper());
    case AppRoutes.addEditTask:
      return MaterialPageRoute(
        builder: (_) => const AddEditTaskPage(),
        settings: settings,
      );
    case AppRoutes.taskDetail:
      return MaterialPageRoute(
        builder: (_) => const TaskDetailPage(),
        settings: settings,
      );
    case AppRoutes.settings:
      return MaterialPageRoute(builder: (_) => const CompleteSettingsPage());
  }
  return null;
}
