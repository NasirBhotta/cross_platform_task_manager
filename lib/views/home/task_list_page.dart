import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task_manager/blocs/auth/auth_bloc.dart';
import 'package:task_manager/blocs/auth/auth_event.dart';
import 'package:task_manager/blocs/auth/auth_state.dart';
import 'package:task_manager/blocs/tasks/task_bloc.dart';
import 'package:task_manager/blocs/tasks/task_event.dart';
import 'package:task_manager/blocs/tasks/task_state.dart';
import 'package:task_manager/routes/app_router.dart';

class TaskListPage extends StatefulWidget {
  const TaskListPage({super.key});

  @override
  State<TaskListPage> createState() => _TaskListPageState();
}

class _TaskListPageState extends State<TaskListPage> {
  String? _currentUserId;

  @override
  void initState() {
    super.initState();
    // Load tasks after the first frame to ensure BLoC is ready
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadTasksIfAuthenticated();
    });
  }

  void _loadTasksIfAuthenticated() {
    final authState = context.read<AuthBloc>().state;
    if (authState is Authenticated) {
      _currentUserId = authState.uid;
      print(
        'TaskListPage - initState: Loading tasks for user: $_currentUserId',
      );
      context.read<TaskBloc>().add(LoadTasks(authState.uid));
    } else {
      print('TaskListPage - initState: User not authenticated');
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, authState) {
        if (authState is! Authenticated) {
          return Scaffold(
            appBar: AppBar(title: const Text('Tasks')),
            body: const Center(child: Text('Please log in to view tasks')),
          );
        }

        final String userId = authState.uid;

        // If user changed, reload tasks
        if (_currentUserId != userId) {
          _currentUserId = userId;
          print('TaskListPage - User changed, loading tasks for: $userId');
          WidgetsBinding.instance.addPostFrameCallback((_) {
            context.read<TaskBloc>().add(LoadTasks(userId));
          });
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('Tasks'),
            actions: [
              IconButton(
                icon: const Icon(Icons.settings),
                onPressed:
                    () => Navigator.pushNamed(context, AppRoutes.settings),
              ),
              IconButton(
                icon: const Icon(Icons.logout),
                onPressed: () {
                  context.read<AuthBloc>().add(SignOutRequested());
                },
              ),
            ],
          ),
          body: BlocConsumer<TaskBloc, TaskState>(
            listener: (context, state) {
              print('TaskListPage - BLoC state changed: ${state.runtimeType}');
              if (state is TaskFailure) {
                print('TaskListPage - Task failure: ${state.message}');
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(state.message)));
              }
            },
            builder: (context, state) {
              print('TaskListPage - Building with state: ${state.runtimeType}');

              if (state is TaskLoading) {
                print('TaskListPage - Showing loading indicator');
                return const Center(child: CircularProgressIndicator());
              }

              if (state is TaskLoaded) {
                final tasks = state.tasks;
                print('TaskListPage - Loaded ${tasks.length} tasks');

                if (tasks.isEmpty) {
                  print('TaskListPage - No tasks available');
                  return const Center(child: Text('No tasks available'));
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: tasks.length,
                  itemBuilder: (context, index) {
                    final task = tasks[index];
                    print(
                      'TaskListPage - Building item $index: ${task.id} - ${task.title}',
                    );

                    return Card(
                      key: ValueKey(task.id),
                      child: ListTile(
                        key: ValueKey('tile_${task.id}'),
                        title: Text(
                          task.title,
                          style: TextStyle(
                            decoration:
                                task.isCompleted
                                    ? TextDecoration.lineThrough
                                    : null,
                          ),
                        ),
                        subtitle:
                            task.description.isNotEmpty
                                ? Text(
                                  task.description,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                )
                                : null,
                        trailing: Checkbox(
                          key: ValueKey('checkbox_${task.id}'),
                          value: task.isCompleted,
                          onChanged: (value) {
                            if (value != null) {
                              print(
                                'TaskListPage - Toggling task ${task.id} to: $value',
                              );
                              context.read<TaskBloc>().add(
                                ToggleComplete(task.id, value),
                              );
                            }
                          },
                        ),

                        // In your TaskListPage, improve the navigation section:
                        // Replace the onTap in your TaskListPage with this enhanced version:
                        onTap: () async {
                          print('=== NAVIGATION DEBUG START ===');
                          print('TaskListPage - Tapping task ${task.id}');
                          print('TaskListPage - Task object: $task');
                          print(
                            'TaskListPage - Task type: ${task.runtimeType}',
                          );
                          print('TaskListPage - Task title: ${task.title}');
                          print(
                            'TaskListPage - Task description: ${task.description}',
                          );

                          // Additional validation
                          if (task.id.toString().isEmpty) {
                            print(
                              'TaskListPage - ERROR: Task ID is null or empty!',
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Invalid task selected'),
                              ),
                            );
                            return;
                          }

                          if (task.title.isEmpty) {
                            print(
                              'TaskListPage - ERROR: Task title is null or empty!',
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Task data is incomplete'),
                              ),
                            );
                            return;
                          }

                          // Test the task object before navigation
                          try {
                            print('TaskListPage - Task validation passed');
                            print(
                              'TaskListPage - About to navigate with route: ${AppRoutes.taskDetail}',
                            );
                            print(
                              'TaskListPage - Passing task as argument: $task',
                            );

                            final result = await Navigator.pushNamed(
                              context,
                              AppRoutes.taskDetail,
                              arguments: task,
                            );

                            print(
                              'TaskListPage - Navigation completed, result: $result',
                            );
                            print('=== NAVIGATION DEBUG END ===');

                            // Refresh tasks when returning from detail page
                            context.read<TaskBloc>().add(LoadTasks(userId));
                          } catch (e, stackTrace) {
                            print('TaskListPage - Navigation error: $e');
                            print('TaskListPage - Stack trace: $stackTrace');
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Navigation failed: $e')),
                            );
                          }
                        },
                      ),
                    );
                  },
                );
              }

              // Handle initial state or other states
              if (state is TaskInitial) {
                print('TaskListPage - Initial state, triggering load');
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  context.read<TaskBloc>().add(LoadTasks(userId));
                });
                return const Center(child: CircularProgressIndicator());
              }

              if (state is TaskFailure) {
                print('TaskListPage - Task failure state: ${state.message}');
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Error: ${state.message}'),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed:
                            () =>
                                context.read<TaskBloc>().add(LoadTasks(userId)),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                );
              }

              print('TaskListPage - Showing start message');
              return const Center(child: Text('Start by adding a task'));
            },
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: () {
              print('TaskListPage - Navigating to add task');
              Navigator.pushNamed(context, AppRoutes.addEditTask).then((
                result,
              ) {
                print('TaskListPage - Returned from add/edit task page');
                // Refresh tasks when returning
                context.read<TaskBloc>().add(LoadTasks(userId));
              });
            },
            child: const Icon(Icons.add),
          ),
        );
      },
    );
  }
}
