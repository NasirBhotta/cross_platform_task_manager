import 'package:hive_flutter/hive_flutter.dart';
import '../models/task.dart';

// Import the OfflineOperation from the previous artifact
enum OfflineOpType { add, update, delete }

class OfflineOperation {
  final OfflineOpType type;
  final TaskModel task;
  final DateTime timestamp;
  final String userId;
  final String? operationId;

  OfflineOperation({
    required this.type,
    required this.task,
    required this.timestamp,
    required this.userId,
    String? operationId,
  }) : operationId =
           operationId ?? DateTime.now().millisecondsSinceEpoch.toString();

  Map<String, dynamic> toMap() => {
    'type': type.name,
    'task': task.toMap(),
    'timestamp': timestamp.toIso8601String(),
    'userId': userId,
    'operationId': operationId,
  };

  factory OfflineOperation.fromMap(Map<String, dynamic> map) =>
      OfflineOperation(
        type: OfflineOpType.values.firstWhere(
          (e) => e.name == map['type'] as String,
        ),
        task: TaskModel.fromMap(Map<String, dynamic>.from(map['task'] as Map)),
        timestamp: DateTime.parse(map['timestamp'] as String),
        userId: map['userId'] as String,
        operationId: map['operationId'] as String?,
      );
}

class LocalTaskRepository {
  static const String tasksBoxName = 'tasks_box';
  static const String opsBoxName = 'offline_ops_box';
  static const String userTasksPrefix = 'user_tasks_';

  Future<void> init() async {
    await Hive.initFlutter();
    if (!Hive.isBoxOpen(tasksBoxName)) {
      await Hive.openBox<Map>(tasksBoxName);
    }
    if (!Hive.isBoxOpen(opsBoxName)) {
      await Hive.openBox<Map>(opsBoxName);
    }
  }

  Box<Map> get _tasksBox => Hive.box<Map>(tasksBoxName);
  Box<Map> get _opsBox => Hive.box<Map>(opsBoxName);

  // Generate user-specific key for task storage
  String _getUserTaskKey(String taskId, String userId) {
    return '$userTasksPrefix${userId}_$taskId';
  }

  // Get all tasks for a specific user
  List<TaskModel> getAllTasks(String userId) {
    if (userId.isEmpty) return [];

    final userPrefix = '$userTasksPrefix$userId';
    final userTasks = <TaskModel>[];

    for (final key in _tasksBox.keys) {
      if (key.toString().startsWith(userPrefix)) {
        try {
          final taskMap = _tasksBox.get(key);
          if (taskMap != null) {
            final task = TaskModel.fromMap(Map<String, dynamic>.from(taskMap));
            if (!task.isDeleted) {
              userTasks.add(task);
            }
          }
        } catch (e) {
          print('Error reading task for key $key: $e');
          // Skip corrupted entries
        }
      }
    }

    // Sort by updated date (most recent first)
    userTasks.sort((a, b) {
      final aDate = a.updatedAt ?? a.createdAt;
      final bDate = b.updatedAt ?? b.createdAt;
      return bDate.compareTo(aDate);
    });

    return userTasks;
  }

  // Get a specific task for a user
  TaskModel? getTask(String taskId, String userId) {
    if (userId.isEmpty || taskId.isEmpty) return null;

    final key = _getUserTaskKey(taskId, userId);
    final taskMap = _tasksBox.get(key);

    if (taskMap != null) {
      try {
        final task = TaskModel.fromMap(Map<String, dynamic>.from(taskMap));
        return task.isDeleted ? null : task;
      } catch (e) {
        print('Error reading task $taskId for user $userId: $e');
        return null;
      }
    }

    return null;
  }

  // Insert or update a task for a specific user
  Future<void> upsertLocal(TaskModel task, String userId) async {
    if (userId.isEmpty || task.id.isEmpty) {
      throw ArgumentError('User ID and Task ID cannot be empty');
    }

    try {
      final key = _getUserTaskKey(task.id, userId);
      await _tasksBox.put(key, task.toMap());
    } catch (e) {
      throw Exception('Failed to save task locally: $e');
    }
  }

  // Delete a task for a specific user
  Future<void> deleteLocal(String taskId, String userId) async {
    if (userId.isEmpty || taskId.isEmpty) {
      throw ArgumentError('User ID and Task ID cannot be empty');
    }

    try {
      final key = _getUserTaskKey(taskId, userId);
      await _tasksBox.delete(key);
    } catch (e) {
      throw Exception('Failed to delete task locally: $e');
    }
  }

  // Clear all tasks for a specific user
  Future<void> clearUserTasks(String userId) async {
    if (userId.isEmpty) return;

    final userPrefix = '$userTasksPrefix$userId';
    final keysToDelete = <String>[];

    for (final key in _tasksBox.keys) {
      if (key.toString().startsWith(userPrefix)) {
        keysToDelete.add(key.toString());
      }
    }

    for (final key in keysToDelete) {
      await _tasksBox.delete(key);
    }
  }

  // Queue an offline operation
  Future<void> enqueueOperation(OfflineOperation op) async {
    try {
      final key = '${op.userId}_${op.operationId}';
      await _opsBox.put(key, op.toMap());
    } catch (e) {
      throw Exception('Failed to enqueue operation: $e');
    }
  }

  // Get all queued operations for a specific user
  List<OfflineOperation> getQueuedOperations(String userId) {
    if (userId.isEmpty) return [];

    final operations = <OfflineOperation>[];

    for (final key in _opsBox.keys) {
      if (key.toString().startsWith('${userId}_')) {
        try {
          final opMap = _opsBox.get(key);
          if (opMap != null) {
            final op = OfflineOperation.fromMap(
              Map<String, dynamic>.from(opMap),
            );
            operations.add(op);
          }
        } catch (e) {
          print('Error reading operation for key $key: $e');
        }
      }
    }

    // Sort by timestamp (oldest first)
    operations.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return operations;
  }

  // Drain operations for a specific user (get and remove)
  List<OfflineOperation> drainOperations(String userId) {
    if (userId.isEmpty) return [];

    final operations = getQueuedOperations(userId);

    // Remove processed operations
    final keysToDelete = <String>[];
    for (final key in _opsBox.keys) {
      if (key.toString().startsWith('${userId}_')) {
        keysToDelete.add(key.toString());
      }
    }

    for (final key in keysToDelete) {
      _opsBox.delete(key);
    }

    return operations;
  }

  // Remove a specific operation
  Future<void> removeOperation(String operationId, String userId) async {
    final key = '${userId}_$operationId';
    await _opsBox.delete(key);
  }

  // Get tasks count for a user
  int getTaskCount(String userId) {
    return getAllTasks(userId).length;
  }

  // Get completed tasks count for a user
  int getCompletedTaskCount(String userId) {
    return getAllTasks(userId).where((task) => task.isCompleted).length;
  }

  // Get pending operations count for a user
  int getPendingOperationsCount(String userId) {
    return getQueuedOperations(userId).length;
  }

  // Search tasks for a user
  List<TaskModel> searchTasks(String userId, String query) {
    if (userId.isEmpty || query.isEmpty) return getAllTasks(userId);

    final allTasks = getAllTasks(userId);
    final lowerQuery = query.toLowerCase();

    return allTasks.where((task) {
      return task.title.toLowerCase().contains(lowerQuery) ||
          task.description.toLowerCase().contains(lowerQuery) ||
          task.labels.any((label) => label.toLowerCase().contains(lowerQuery));
    }).toList();
  }

  // Filter tasks for a user
  List<TaskModel> filterTasks(String userId, TaskFilter filter) {
    final allTasks = getAllTasks(userId);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));

    switch (filter) {
      case TaskFilter.all:
        return allTasks;
      case TaskFilter.completed:
        return allTasks.where((task) => task.isCompleted).toList();
      case TaskFilter.pending:
        return allTasks.where((task) => !task.isCompleted).toList();
      case TaskFilter.today:
        return allTasks.where((task) {
          if (task.dueDate == null) return false;
          return task.dueDate!.isAfter(today) &&
              task.dueDate!.isBefore(tomorrow);
        }).toList();
      case TaskFilter.overdue:
        return allTasks.where((task) {
          if (task.dueDate == null || task.isCompleted) return false;
          return task.dueDate!.isBefore(now);
        }).toList();
      case TaskFilter.highPriority:
        return allTasks.where((task) => task.priority >= 3).toList();
    }
  }
}

enum TaskFilter { all, completed, pending, today, overdue, highPriority }
