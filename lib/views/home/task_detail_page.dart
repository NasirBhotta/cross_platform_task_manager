import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../blocs/tasks/task_bloc.dart';
import '../../blocs/tasks/task_event.dart';
import '../../blocs/tasks/task_state.dart';
import '../../models/task.dart';
import '../../routes/app_router.dart';

class TaskDetailPage extends StatefulWidget {
  const TaskDetailPage({super.key});

  @override
  State<TaskDetailPage> createState() => _TaskDetailPageState();
}

class _TaskDetailPageState extends State<TaskDetailPage> {
  TaskModel? _task;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    // Get route information for debugging
    final route = ModalRoute.of(context);
    final arguments = route?.settings.arguments;

    print('TaskDetailPage - Route: ${route?.settings.name}');
    print('TaskDetailPage - Arguments type: ${arguments.runtimeType}');
    print('TaskDetailPage - Arguments: $arguments');

    if (arguments == null) {
      print('TaskDetailPage - ERROR: Arguments are null');
      return;
    }

    if (arguments is TaskModel) {
      setState(() {
        _task = arguments;
      });
      print('TaskDetailPage - SUCCESS: Task loaded from arguments');
      print('TaskDetailPage - Task ID: ${_task?.id}');
      print('TaskDetailPage - Task Title: ${_task?.title}');
    } else {
      print('TaskDetailPage - ERROR: Arguments are not TaskModel');
      print('TaskDetailPage - Actual type: ${arguments.runtimeType}');

      // Try to handle if it's a Map (common serialization issue)
      if (arguments is Map) {
        print('TaskDetailPage - Arguments as Map: $arguments');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // If task is still null, show error state
    if (_task == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Task Detail')),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 64, color: Colors.red),
              SizedBox(height: 16),
              Text('Task not found'),
              SizedBox(height: 8),
              Text('Please go back and try again.'),
            ],
          ),
        ),
      );
    }

    return BlocBuilder<TaskBloc, TaskState>(
      builder: (context, taskState) {
        // Get the current version of the task from state if available
        TaskModel currentTask = _task!;
        if (taskState is TaskLoaded) {
          final updatedTask = taskState.tasks.firstWhere(
            (t) => t.id == _task!.id,
            orElse: () => _task!,
          );
          currentTask = updatedTask;
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('Task Detail'),
            actions: [
              IconButton(
                icon: const Icon(Icons.edit),
                onPressed: () => _navigateToEdit(context, currentTask),
              ),
              PopupMenuButton<String>(
                onSelected:
                    (value) => _handleMenuAction(context, value, currentTask),
                itemBuilder:
                    (context) => [
                      const PopupMenuItem(
                        value: 'toggle',
                        child: Text('Toggle Complete'),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text('Delete'),
                      ),
                    ],
              ),
            ],
          ),
          body: BlocListener<TaskBloc, TaskState>(
            listener: (context, state) {
              if (state is TaskFailure) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(state.message)));
              }
            },
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          currentTask.title,
                          style: Theme.of(
                            context,
                          ).textTheme.headlineSmall?.copyWith(
                            decoration:
                                currentTask.isCompleted
                                    ? TextDecoration.lineThrough
                                    : null,
                          ),
                        ),
                      ),
                      Checkbox(
                        value: currentTask.isCompleted,
                        onChanged:
                            (value) => _toggleComplete(
                              context,
                              currentTask,
                              value ?? false,
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (currentTask.description.isNotEmpty) ...[
                    Text(
                      'Description',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(currentTask.description),
                    const SizedBox(height: 16),
                  ],
                  if (currentTask.dueDate != null) ...[
                    Text(
                      'Due Date',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(_formatDate(currentTask.dueDate!)),
                    const SizedBox(height: 16),
                  ],
                  if (currentTask.reminderAt != null) ...[
                    Text(
                      'Reminder',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(_formatDate(currentTask.reminderAt!)),
                    const SizedBox(height: 16),
                  ],
                  Text(
                    'Priority',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(_getPriorityText(currentTask.priority)),
                  const SizedBox(height: 16),
                  if (currentTask.labels.isNotEmpty) ...[
                    Text(
                      'Labels',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children:
                          currentTask.labels
                              .map((label) => Chip(label: Text(label)))
                              .toList(),
                    ),
                    const SizedBox(height: 16),
                  ],
                  Text(
                    'Created',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(_formatDate(currentTask.createdAt)),
                  if (currentTask.updatedAt != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      'Last Updated',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(_formatDate(currentTask.updatedAt!)),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _navigateToEdit(BuildContext context, TaskModel task) {
    Navigator.pushNamed(context, AppRoutes.addEditTask, arguments: task);
  }

  void _handleMenuAction(BuildContext context, String action, TaskModel task) {
    switch (action) {
      case 'toggle':
        _toggleComplete(context, task, !task.isCompleted);
        break;
      case 'delete':
        _showDeleteDialog(context, task);
        break;
    }
  }

  void _toggleComplete(BuildContext context, TaskModel task, bool isCompleted) {
    context.read<TaskBloc>().add(ToggleComplete(task.id, isCompleted));
  }

  void _showDeleteDialog(BuildContext context, TaskModel task) {
    showDialog(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            title: const Text('Delete Task'),
            content: Text('Are you sure you want to delete "${task.title}"?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  context.read<TaskBloc>().add(DeleteTask(task.id));
                  Navigator.of(context).pop(); // Go back to task list
                },
                child: const Text('Delete'),
              ),
            ],
          ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} at ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }

  String _getPriorityText(int priority) {
    switch (priority) {
      case 1:
        return 'Low';
      case 2:
        return 'Medium';
      case 3:
        return 'High';
      case 4:
        return 'Urgent';
      default:
        return 'Normal';
    }
  }
}
