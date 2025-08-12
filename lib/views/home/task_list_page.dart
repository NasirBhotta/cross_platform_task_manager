import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task_manager/blocs/auth/auth_bloc.dart';
import 'package:task_manager/blocs/auth/auth_state.dart';
import '../../blocs/tasks/task_bloc.dart';
import '../../blocs/tasks/task_event.dart';
import '../../blocs/tasks/task_state.dart';
import '../../routes/app_router.dart';
import '../../models/task.dart';

class TaskListPage extends StatefulWidget {
  const TaskListPage({super.key});

  @override
  State<TaskListPage> createState() => _TaskListPageState();
}

class _TaskListPageState extends State<TaskListPage> {
  @override
  void initState() {
    super.initState();
    final userState = context.read<AuthBloc>().state;
    if (userState is Authenticated) {
      context.read<TaskBloc>().add(LoadTasks(userState.uid));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tasks'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.pushNamed(context, AppRoutes.settings),
          ),
        ],
      ),
      body: BlocBuilder<TaskBloc, TaskState>(
        builder: (context, state) {
          if (state is TaskLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          final tasks = state is TaskLoaded ? state.tasks : <TaskModel>[];
          if (tasks.isEmpty) return const Center(child: Text('No tasks yet'));
          return ListView.separated(
            itemCount: tasks.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final t = tasks[index];
              return ListTile(
                title: Text(t.title),
                subtitle: Text(t.description),
                trailing: Checkbox(
                  value: t.isCompleted,
                  onChanged:
                      (val) => context.read<TaskBloc>().add(
                        ToggleComplete(t.id, val ?? false),
                      ),
                ),
                onTap:
                    () => Navigator.pushNamed(
                      context,
                      AppRoutes.taskDetail,
                      arguments: t,
                    ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.pushNamed(context, AppRoutes.addEditTask),
        child: const Icon(Icons.add),
      ),
    );
  }
}
