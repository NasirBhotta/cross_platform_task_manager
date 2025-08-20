import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:task_manager/blocs/auth/auth_bloc.dart';
import 'package:task_manager/blocs/auth/auth_event.dart';
import 'package:task_manager/blocs/auth/auth_state.dart';
import 'package:task_manager/blocs/tasks/task_bloc.dart';
import 'package:task_manager/blocs/tasks/task_event.dart';
import 'package:task_manager/blocs/tasks/task_state.dart';
import 'package:task_manager/models/task.dart';
import 'package:task_manager/routes/app_router.dart';
import 'package:task_manager/services/notification_service.dart';

class TaskListPage extends StatefulWidget {
  const TaskListPage({super.key});

  @override
  State<TaskListPage> createState() => _TaskListPageState();
}

class _TaskListPageState extends State<TaskListPage> {
  String? _currentUserId;
  String _searchQuery = '';
  String _filterStatus = 'all'; // all, completed, pending
  int _filterPriority = -1; // -1 = all, 0-4 = specific priority
  final TextEditingController _searchController = TextEditingController();
  final EnhancedNotificationService _notificationService =
      GetIt.instance<EnhancedNotificationService>();

  @override
  void initState() {
    super.initState();
    // Load tasks after the first frame to ensure BLoC is ready
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadTasksIfAuthenticated();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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

  List<TaskModel> _filterTasks(List<TaskModel> tasks) {
    return tasks.where((task) {
      // Search filter
      if (_searchQuery.isNotEmpty) {
        final searchLower = _searchQuery.toLowerCase();
        final titleMatch = task.title.toLowerCase().contains(searchLower);
        final descMatch = task.description.toLowerCase().contains(searchLower);
        final labelMatch = task.labels.any(
          (label) => label.toLowerCase().contains(searchLower),
        );

        if (!titleMatch && !descMatch && !labelMatch) {
          return false;
        }
      }

      // Status filter
      if (_filterStatus == 'completed' && !task.isCompleted) {
        return false;
      }
      if (_filterStatus == 'pending' && task.isCompleted) {
        return false;
      }

      // Priority filter
      if (_filterPriority != -1 && task.priority != _filterPriority) {
        return false;
      }

      return true;
    }).toList();
  }

  List<TaskModel> _getOverdueTasks(List<TaskModel> tasks) {
    final now = DateTime.now();
    return tasks
        .where(
          (task) =>
              task.dueDate != null &&
              now.isAfter(task.dueDate!) &&
              !task.isCompleted,
        )
        .toList();
  }

  String _buildFilterSummary(int totalTasks, int filteredTasks) {
    final List<String> activeFilters = [];

    if (_searchQuery.isNotEmpty) {
      activeFilters.add('Search: "$_searchQuery"');
    }

    if (_filterStatus != 'all') {
      activeFilters.add('Status: $_filterStatus');
    }

    if (_filterPriority != -1) {
      activeFilters.add('Priority: ${_getPriorityText(_filterPriority)}');
    }

    return 'Showing $filteredTasks of $totalTasks tasks${activeFilters.isNotEmpty ? ' • ${activeFilters.join(' • ')}' : ''}';
  }

  void _clearFilters() {
    setState(() {
      _searchQuery = '';
      _filterStatus = 'all';
      _filterPriority = -1;
      _searchController.clear();
    });
  }

  void _showSearchDialog() {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Search Tasks'),
            content: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                hintText: 'Enter search terms...',
                prefixIcon: Icon(Icons.search),
              ),
              autofocus: true,
              onSubmitted: (value) {
                setState(() {
                  _searchQuery = value;
                });
                Navigator.of(context).pop();
              },
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _searchQuery = _searchController.text;
                  });
                  Navigator.of(context).pop();
                },
                child: const Text('Search'),
              ),
            ],
          ),
    );
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder:
          (context) => StatefulBuilder(
            builder:
                (context, setDialogState) => AlertDialog(
                  title: const Text('Filter Tasks'),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Status'),
                      DropdownButtonFormField<String>(
                        value: _filterStatus,
                        items: const [
                          DropdownMenuItem(
                            value: 'all',
                            child: Text('All Tasks'),
                          ),
                          DropdownMenuItem(
                            value: 'pending',
                            child: Text('Pending'),
                          ),
                          DropdownMenuItem(
                            value: 'completed',
                            child: Text('Completed'),
                          ),
                        ],
                        onChanged:
                            (value) => setDialogState(
                              () => _filterStatus = value ?? 'all',
                            ),
                      ),
                      const SizedBox(height: 16),
                      const Text('Priority'),
                      DropdownButtonFormField<int>(
                        value: _filterPriority,
                        items: const [
                          DropdownMenuItem(
                            value: -1,
                            child: Text('All Priorities'),
                          ),
                          DropdownMenuItem(value: 0, child: Text('Normal')),
                          DropdownMenuItem(value: 1, child: Text('Low')),
                          DropdownMenuItem(value: 2, child: Text('Medium')),
                          DropdownMenuItem(value: 3, child: Text('High')),
                          DropdownMenuItem(value: 4, child: Text('Urgent')),
                        ],
                        onChanged:
                            (value) => setDialogState(
                              () => _filterPriority = value ?? -1,
                            ),
                      ),
                    ],
                  ),
                  actions: [
                    TextButton(
                      onPressed: () {
                        setDialogState(() {
                          _filterStatus = 'all';
                          _filterPriority = -1;
                        });
                      },
                      child: const Text('Clear'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        setState(() {}); // Trigger rebuild with new filters
                        Navigator.of(context).pop();
                      },
                      child: const Text('Apply'),
                    ),
                  ],
                ),
          ),
    );
  }

  void _handleAppBarMenuAction(String action) {
    final userId = _currentUserId;

    switch (action) {
      case 'settings':
        Navigator.pushNamed(context, AppRoutes.settings);
        break;
      case 'test_notification':
        _testNotification();
        break;
      case 'refresh':
        if (userId != null) {
          context.read<TaskBloc>().add(LoadTasks(userId));
        }
        break;
      case 'logout':
        context.read<AuthBloc>().add(SignOutRequested());
        break;
    }
  }

  Future<void> _testNotification() async {
    try {
      await _notificationService.showNotification(
        id: DateTime.now().millisecondsSinceEpoch,
        title: 'Test Notification',
        body: 'This is a test notification from Task Manager!',
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Test notification sent!'),
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to send notification: $e'),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Future<void> _navigateToTaskDetail(TaskModel task, String userId) async {
    print('=== NAVIGATION DEBUG START ===');
    print('TaskListPage - Tapping task ${task.id}');
    print('TaskListPage - Task object: $task');
    print('TaskListPage - Task type: ${task.runtimeType}');
    print('TaskListPage - Task title: ${task.title}');
    print('TaskListPage - Task description: ${task.description}');

    // Additional validation
    if (task.id.toString().isEmpty) {
      print('TaskListPage - ERROR: Task ID is null or empty!');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Invalid task selected')));
      return;
    }

    if (task.title.isEmpty) {
      print('TaskListPage - ERROR: Task title is null or empty!');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Task data is incomplete')));
      return;
    }

    // Test the task object before navigation
    try {
      print('TaskListPage - Task validation passed');
      print(
        'TaskListPage - About to navigate with route: ${AppRoutes.taskDetail}',
      );
      print('TaskListPage - Passing task as argument: $task');

      final result = await Navigator.pushNamed(
        context,
        AppRoutes.taskDetail,
        arguments: task,
      );

      print('TaskListPage - Navigation completed, result: $result');
      print('=== NAVIGATION DEBUG END ===');

      // Refresh tasks when returning from detail page
      context.read<TaskBloc>().add(LoadTasks(userId));
    } catch (e, stackTrace) {
      print('TaskListPage - Navigation error: $e');
      print('TaskListPage - Stack trace: $stackTrace');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Navigation failed: $e')));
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
                icon: const Icon(Icons.search),
                onPressed: _showSearchDialog,
                tooltip: 'Search Tasks',
              ),
              IconButton(
                icon: const Icon(Icons.filter_list),
                onPressed: _showFilterDialog,
                tooltip: 'Filter Tasks',
              ),
              PopupMenuButton<String>(
                onSelected: _handleAppBarMenuAction,
                itemBuilder:
                    (context) => [
                      const PopupMenuItem(
                        value: 'settings',
                        child: Row(
                          children: [
                            Icon(Icons.settings),
                            SizedBox(width: 8),
                            Text('Settings'),
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'test_notification',
                        child: Row(
                          children: [
                            Icon(Icons.notifications_active),
                            SizedBox(width: 8),
                            Text('Test Notification'),
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'refresh',
                        child: Row(
                          children: [
                            Icon(Icons.refresh),
                            SizedBox(width: 8),
                            Text('Refresh'),
                          ],
                        ),
                      ),
                      const PopupMenuDivider(),
                      const PopupMenuItem(
                        value: 'logout',
                        child: Row(
                          children: [
                            Icon(Icons.logout, color: Colors.red),
                            SizedBox(width: 8),
                            Text(
                              'Sign Out',
                              style: TextStyle(color: Colors.red),
                            ),
                          ],
                        ),
                      ),
                    ],
              ),
            ],
          ),
          body: BlocConsumer<TaskBloc, TaskState>(
            listener: (context, state) {
              print('TaskListPage - BLoC state changed: ${state.runtimeType}');
              if (state is TaskFailure) {
                print('TaskListPage - Task failure: ${state.message}');
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(state.message),
                    action: SnackBarAction(
                      label: 'Retry',
                      onPressed:
                          () => context.read<TaskBloc>().add(LoadTasks(userId)),
                    ),
                  ),
                );
              }
            },
            builder: (context, state) {
              print('TaskListPage - Building with state: ${state.runtimeType}');

              if (state is TaskLoading) {
                print('TaskListPage - Showing loading indicator');
                return const Center(child: CircularProgressIndicator());
              }

              if (state is TaskLoaded) {
                final allTasks = state.tasks;
                final filteredTasks = _filterTasks(allTasks);
                print(
                  'TaskListPage - Loaded ${allTasks.length} tasks, filtered to ${filteredTasks.length}',
                );

                return Column(
                  children: [
                    // Search and Filter Bar
                    if (_searchQuery.isNotEmpty ||
                        _filterStatus != 'all' ||
                        _filterPriority != -1)
                      Container(
                        padding: const EdgeInsets.all(8),
                        color:
                            Theme.of(
                              context,
                            ).colorScheme.surfaceContainerHighest,
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                _buildFilterSummary(
                                  allTasks.length,
                                  filteredTasks.length,
                                ),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                            TextButton(
                              onPressed: _clearFilters,
                              child: const Text('Clear Filters'),
                            ),
                          ],
                        ),
                      ),

                    // Task Statistics
                    if (allTasks.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Expanded(
                              child: _buildStatCard(
                                'Total',
                                allTasks.length.toString(),
                                Icons.list,
                                Colors.blue,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _buildStatCard(
                                'Completed',
                                allTasks
                                    .where((t) => t.isCompleted)
                                    .length
                                    .toString(),
                                Icons.check_circle,
                                Colors.green,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _buildStatCard(
                                'Pending',
                                allTasks
                                    .where((t) => !t.isCompleted)
                                    .length
                                    .toString(),
                                Icons.pending,
                                Colors.orange,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _buildStatCard(
                                'Overdue',
                                _getOverdueTasks(allTasks).length.toString(),
                                Icons.warning,
                                Colors.red,
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Task List
                    Expanded(
                      child:
                          filteredTasks.isEmpty
                              ? _buildEmptyState(allTasks.isEmpty)
                              : RefreshIndicator(
                                onRefresh: () async {
                                  context.read<TaskBloc>().add(
                                    LoadTasks(userId),
                                  );
                                },
                                child: ListView.builder(
                                  padding: const EdgeInsets.all(8),
                                  itemCount: filteredTasks.length,
                                  itemBuilder: (context, index) {
                                    final task = filteredTasks[index];
                                    print(
                                      'TaskListPage - Building item $index: ${task.id} - ${task.title}',
                                    );

                                    return _buildTaskCard(task, userId);
                                  },
                                ),
                              ),
                    ),
                  ],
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
                      const Icon(
                        Icons.error_outline,
                        size: 64,
                        color: Colors.red,
                      ),
                      const SizedBox(height: 16),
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
            tooltip: 'Add New Task',
            child: const Icon(Icons.add),
          ),
        );
      },
    );
  }

  Widget _buildTaskCard(TaskModel task, String userId) {
    final isOverdue =
        task.dueDate != null &&
        DateTime.now().isAfter(task.dueDate!) &&
        !task.isCompleted;

    return Card(
      key: ValueKey(task.id),
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _navigateToTaskDetail(task, userId),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Checkbox(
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
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          task.title,
                          style: Theme.of(
                            context,
                          ).textTheme.titleMedium?.copyWith(
                            decoration:
                                task.isCompleted
                                    ? TextDecoration.lineThrough
                                    : null,
                            color:
                                task.isCompleted
                                    ? Theme.of(
                                      context,
                                    ).colorScheme.onSurface.withOpacity(0.6)
                                    : null,
                          ),
                        ),
                        if (task.description.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            task.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(
                              context,
                            ).textTheme.bodySmall?.copyWith(
                              color:
                                  task.isCompleted
                                      ? Theme.of(
                                        context,
                                      ).colorScheme.onSurface.withOpacity(0.4)
                                      : Theme.of(
                                        context,
                                      ).colorScheme.onSurface.withOpacity(0.7),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  // Priority indicator
                  if (task.priority > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _getPriorityColor(
                          task.priority,
                        ).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _getPriorityColor(
                            task.priority,
                          ).withOpacity(0.3),
                        ),
                      ),
                      child: Text(
                        _getPriorityText(task.priority),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: _getPriorityColor(task.priority),
                        ),
                      ),
                    ),
                ],
              ),

              // Task metadata row
              if (task.dueDate != null ||
                  task.reminderAt != null ||
                  task.labels.isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    // Due date
                    if (task.dueDate != null) ...[
                      Icon(
                        Icons.calendar_today,
                        size: 14,
                        color: isOverdue ? Colors.red : Colors.grey[600],
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _formatShortDate(task.dueDate!),
                        style: TextStyle(
                          fontSize: 12,
                          color: isOverdue ? Colors.red : Colors.grey[600],
                          fontWeight:
                              isOverdue ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                      if (isOverdue) ...[
                        const SizedBox(width: 4),
                        const Text(
                          '(Overdue)',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                      const SizedBox(width: 12),
                    ],

                    // Reminder
                    if (task.reminderAt != null) ...[
                      Icon(
                        Icons.notifications,
                        size: 14,
                        color: Colors.grey[600],
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _formatShortDate(task.reminderAt!),
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                      const SizedBox(width: 12),
                    ],

                    // Labels
                    if (task.labels.isNotEmpty) ...[
                      Icon(Icons.label, size: 14, color: Colors.grey[600]),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          task.labels.join(', '),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(title, style: TextStyle(fontSize: 10, color: color)),
        ],
      ),
    );
  }

  Widget _buildEmptyState(bool isCompletelyEmpty) {
    if (isCompletelyEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.task_alt, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No tasks yet!',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text(
              'Tap the + button to create your first task',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    } else {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.filter_list_off, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            const Text(
              'No tasks match your filters',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Try adjusting your search or filter criteria',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _clearFilters,
              child: const Text('Clear Filters'),
            ),
          ],
        ),
      );
    }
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

  String _formatShortDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final taskDate = DateTime(date.year, date.month, date.day);

    if (taskDate == today) {
      return 'Today ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } else if (taskDate == today.add(const Duration(days: 1))) {
      return 'Tomorrow ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } else if (taskDate == today.subtract(const Duration(days: 1))) {
      return 'Yesterday ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }
}
