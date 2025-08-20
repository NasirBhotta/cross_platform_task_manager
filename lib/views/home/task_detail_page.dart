import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:task_manager/services/notification_service.dart';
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
  bool _isLoading = false;
  bool _shouldNavigateBack = false;
  final EnhancedNotificationService _notificationService =
      GetIt.instance<EnhancedNotificationService>();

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
                onPressed:
                    _isLoading
                        ? null
                        : () => _navigateToEdit(context, currentTask),
                tooltip: 'Edit Task',
              ),
              PopupMenuButton<String>(
                onSelected:
                    (value) => _handleMenuAction(context, value, currentTask),
                enabled: !_isLoading,
                itemBuilder:
                    (context) => [
                      PopupMenuItem(
                        value: 'toggle',
                        child: Row(
                          children: [
                            Icon(
                              currentTask.isCompleted
                                  ? Icons.check_box_outline_blank
                                  : Icons.check_box,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              currentTask.isCompleted
                                  ? 'Mark Incomplete'
                                  : 'Mark Complete',
                            ),
                          ],
                        ),
                      ),
                      if (currentTask.reminderAt != null)
                        const PopupMenuItem(
                          value: 'test_notification',
                          child: Row(
                            children: [
                              Icon(Icons.notifications_active),
                              SizedBox(width: 8),
                              Text('Test Reminder'),
                            ],
                          ),
                        ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete, color: Colors.red),
                            SizedBox(width: 8),
                            Text('Delete', style: TextStyle(color: Colors.red)),
                          ],
                        ),
                      ),
                    ],
              ),
            ],
          ),
          body: BlocListener<TaskBloc, TaskState>(
            listener: (context, state) {
              if (state is TaskLoaded) {
                final taskExists = state.tasks.any((t) => t.id == _task!.id);
                if (!taskExists && _shouldNavigateBack) {
                  // Task was deleted, schedule navigation for next frame
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      Navigator.of(context).pushNamedAndRemoveUntil(
                        AppRoutes.home,
                        (route) => false,
                      );
                    }
                  });
                }
                setState(() {
                  _isLoading = false;
                  _shouldNavigateBack = false;
                });
              } else if (state is TaskFailure) {
                setState(() {
                  _isLoading = false;
                  _shouldNavigateBack = false;
                });
                if (mounted) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text(state.message)));
                }
              }
            },
            child:
                _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Task completion status and title
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                children: [
                                  Checkbox(
                                    value: currentTask.isCompleted,
                                    onChanged:
                                        (value) => _toggleComplete(
                                          context,
                                          currentTask,
                                          value ?? false,
                                        ),
                                  ),
                                  const SizedBox(width: 12),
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
                                        color:
                                            currentTask.isCompleted
                                                ? Theme.of(context)
                                                    .colorScheme
                                                    .onSurface
                                                    .withOpacity(0.6)
                                                : null,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Description
                          if (currentTask.description.isNotEmpty) ...[
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(Icons.description, size: 20),
                                        const SizedBox(width: 8),
                                        Text(
                                          'Description',
                                          style: Theme.of(
                                            context,
                                          ).textTheme.titleMedium?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      currentTask.description,
                                      style:
                                          Theme.of(
                                            context,
                                          ).textTheme.bodyMedium,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],

                          // Dates and Priority Row
                          Row(
                            children: [
                              // Due Date
                              if (currentTask.dueDate != null)
                                Expanded(
                                  child: Card(
                                    child: Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Icon(
                                                Icons.calendar_today,
                                                size: 20,
                                                color:
                                                    _isOverdue(
                                                          currentTask.dueDate!,
                                                        )
                                                        ? Colors.red
                                                        : Theme.of(
                                                          context,
                                                        ).colorScheme.primary,
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                'Due Date',
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .titleSmall
                                                    ?.copyWith(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            _formatDate(currentTask.dueDate!),
                                            style: Theme.of(
                                              context,
                                            ).textTheme.bodySmall?.copyWith(
                                              color:
                                                  _isOverdue(
                                                        currentTask.dueDate!,
                                                      )
                                                      ? Colors.red
                                                      : null,
                                            ),
                                          ),
                                          if (_isOverdue(currentTask.dueDate!))
                                            const Text(
                                              'Overdue',
                                              style: TextStyle(
                                                color: Colors.red,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 12,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),

                              if (currentTask.dueDate != null)
                                const SizedBox(width: 8),

                              // Priority
                              Expanded(
                                child: Card(
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.flag,
                                              size: 20,
                                              color: _getPriorityColor(
                                                currentTask.priority,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              'Priority',
                                              style: Theme.of(
                                                context,
                                              ).textTheme.titleSmall?.copyWith(
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          _getPriorityText(
                                            currentTask.priority,
                                          ),
                                          style: Theme.of(
                                            context,
                                          ).textTheme.bodySmall?.copyWith(
                                            color: _getPriorityColor(
                                              currentTask.priority,
                                            ),
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Reminder
                          if (currentTask.reminderAt != null) ...[
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.notification_important,
                                          size: 20,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          'Reminder',
                                          style: Theme.of(
                                            context,
                                          ).textTheme.titleMedium?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const Spacer(),
                                        TextButton.icon(
                                          onPressed:
                                              () => _testReminder(currentTask),
                                          icon: const Icon(
                                            Icons.play_arrow,
                                            size: 16,
                                          ),
                                          label: const Text(
                                            'Test',
                                            style: TextStyle(fontSize: 12),
                                          ),
                                          style: TextButton.styleFrom(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            minimumSize: Size.zero,
                                            tapTargetSize:
                                                MaterialTapTargetSize
                                                    .shrinkWrap,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      _formatDate(currentTask.reminderAt!),
                                      style:
                                          Theme.of(
                                            context,
                                          ).textTheme.bodyMedium,
                                    ),
                                    if (_isReminderUpcoming(
                                      currentTask.reminderAt!,
                                    ))
                                      Container(
                                        margin: const EdgeInsets.only(top: 8),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.orange.withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: const Text(
                                          'Reminder upcoming',
                                          style: TextStyle(
                                            color: Colors.orange,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],

                          // Labels
                          if (currentTask.labels.isNotEmpty) ...[
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(Icons.label, size: 20),
                                        const SizedBox(width: 8),
                                        Text(
                                          'Labels',
                                          style: Theme.of(
                                            context,
                                          ).textTheme.titleMedium?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 4,
                                      children:
                                          currentTask.labels
                                              .map(
                                                (label) => Chip(
                                                  label: Text(label),
                                                  backgroundColor:
                                                      Theme.of(context)
                                                          .colorScheme
                                                          .primaryContainer,
                                                  labelStyle: TextStyle(
                                                    color:
                                                        Theme.of(context)
                                                            .colorScheme
                                                            .onPrimaryContainer,
                                                  ),
                                                ),
                                              )
                                              .toList(),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],

                          // Timestamps
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.info, size: 20),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Task Information',
                                        style: Theme.of(
                                          context,
                                        ).textTheme.titleMedium?.copyWith(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  _buildInfoRow(
                                    'Created',
                                    _formatDate(currentTask.createdAt),
                                  ),
                                  if (currentTask.updatedAt != null) ...[
                                    const SizedBox(height: 8),
                                    _buildInfoRow(
                                      'Last Updated',
                                      _formatDate(currentTask.updatedAt!),
                                    ),
                                  ],
                                  const SizedBox(height: 8),
                                  _buildInfoRow(
                                    'Status',
                                    currentTask.isCompleted
                                        ? 'Completed'
                                        : 'Pending',
                                  ),
                                  const SizedBox(height: 8),
                                  _buildInfoRow('Task ID', currentTask.id),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 32),

                          // Action Buttons
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed:
                                      _isLoading
                                          ? null
                                          : () => _navigateToEdit(
                                            context,
                                            currentTask,
                                          ),
                                  icon: const Icon(Icons.edit),
                                  label: const Text('Edit Task'),
                                  style: ElevatedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed:
                                      _isLoading
                                          ? null
                                          : () => _toggleComplete(
                                            context,
                                            currentTask,
                                            !currentTask.isCompleted,
                                          ),
                                  icon: Icon(
                                    currentTask.isCompleted
                                        ? Icons.undo
                                        : Icons.check,
                                  ),
                                  label: Text(
                                    currentTask.isCompleted
                                        ? 'Mark Incomplete'
                                        : 'Mark Complete',
                                    style: TextStyle(
                                      color:
                                          Theme.of(
                                            context,
                                          ).colorScheme.onPrimary,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor:
                                        currentTask.isCompleted
                                            ? Theme.of(
                                              context,
                                            ).colorScheme.secondary
                                            : Theme.of(
                                              context,
                                            ).colorScheme.primary,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
          ),
        );
      },
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100,
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
        ),
        const Text(': '),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.8),
            ),
          ),
        ),
      ],
    );
  }

  void _navigateToEdit(BuildContext context, TaskModel task) async {
    final result = await Navigator.pushNamed(
      context,
      AppRoutes.addEditTask,
      arguments: task,
    );

    // If the task was updated/deleted from the edit page, handle it
    if (result == 'deleted') {
      // Navigate back to home
      Navigator.of(context).pushReplacementNamed(AppRoutes.home);
    }
  }

  void _handleMenuAction(BuildContext context, String action, TaskModel task) {
    switch (action) {
      case 'toggle':
        _toggleComplete(context, task, !task.isCompleted);
        break;
      case 'test_notification':
        _testReminder(task);
        break;
      case 'delete':
        _showDeleteDialog(context, task);
        break;
    }
  }

  void _toggleComplete(BuildContext context, TaskModel task, bool isCompleted) {
    setState(() {
      _isLoading = true;
    });

    print('TaskDetailPage - Toggling task ${task.id} to: $isCompleted');
    context.read<TaskBloc>().add(ToggleComplete(task.id, isCompleted));
  }

  Future<void> _testReminder(TaskModel task) async {
    try {
      await _notificationService.showNotification(
        id: task.id.hashCode,
        title: 'Task Reminder: ${task.title}',
        body:
            task.description.isNotEmpty
                ? task.description
                : 'Don\'t forget to complete this task!',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Test reminder sent!'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to send test reminder: $e'),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  void _showDeleteDialog(BuildContext context, TaskModel task) {
    showDialog(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            title: const Text('Delete Task'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Are you sure you want to delete "${task.title}"?'),
                const SizedBox(height: 8),
                const Text(
                  'This action cannot be undone.',
                  style: TextStyle(color: Colors.red, fontSize: 12),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () async {
                  Navigator.of(dialogContext).pop();
                  setState(() {
                    _isLoading = true;
                    _shouldNavigateBack = true;
                  });

                  try {
                    // Cancel reminder notification if exists
                    if (task.reminderAt != null) {
                      await _notificationService.cancelTaskReminder(task.id);
                    }

                    context.read<TaskBloc>().add(DeleteTask(task.id));

                    // Navigate back to home using replacement to clear the stack
                    Navigator.of(context).pushNamedAndRemoveUntil(
                      AppRoutes.home,
                      (Route<dynamic> route) => false,
                    );

                    // Show confirmation
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Task deleted successfully'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  } catch (e) {
                    setState(() {
                      _isLoading = false;
                    });

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Failed to delete task: $e'),
                        duration: const Duration(seconds: 3),
                      ),
                    );
                  }
                },
                style: TextButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                ),
                child: const Text('Delete'),
              ),
            ],
          ),
    );
  }

  bool _isOverdue(DateTime dueDate) {
    return DateTime.now().isAfter(dueDate);
  }

  bool _isReminderUpcoming(DateTime reminderDate) {
    final now = DateTime.now();
    final difference = reminderDate.difference(now);
    return difference.inDays <= 1 && difference.inMinutes > 0;
  }

  Color _getPriorityColor(int priority) {
    switch (priority) {
      case 1: // Low
        return Colors.blue;
      case 2: // Medium
        return Colors.orange;
      case 3: // High
        return Colors.red;
      case 4: // Urgent
        return Colors.purple;
      default: // Normal
        return Colors.grey;
    }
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
