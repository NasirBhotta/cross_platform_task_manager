// repositories/local_task_repository.dart
import 'dart:async';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/task.dart';

enum OfflineOpType { add, update, delete }

class OfflineOperation {
  final OfflineOpType type;
  final TaskModel task;
  final DateTime timestamp;
  final String userId;
  final String operationId;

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

  factory OfflineOperation.fromMap(Map<String, dynamic> map) {
    return OfflineOperation(
      type: OfflineOpType.values.firstWhere(
        (e) => e.name == (map['type'] as String),
      ),
      task: TaskModel.fromMap(Map<String, dynamic>.from(map['task'] as Map)),
      timestamp: DateTime.parse(map['timestamp'] as String),
      userId: map['userId'] as String,
      operationId: map['operationId'] as String?,
    );
  }
}

class LocalTaskRepository {
  static const String tasksBoxName = 'tasks_box';
  static const String opsBoxName = 'offline_ops_box';
  static const String userTasksPrefix = 'user_tasks_';

  final StreamController<void> _changesController =
      StreamController<void>.broadcast();

  Stream<void> get changes => _changesController.stream;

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

  String _getUserTaskKey(String taskId, String userId) =>
      '$userTasksPrefix${userId}_$taskId';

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
          // skip corrupted
          print('Error reading task for key $key: $e');
        }
      }
    }

    // Sort by updatedAt (or createdAt) descending
    userTasks.sort((a, b) {
      final aDate = a.updatedAt ?? a.createdAt;
      final bDate = b.updatedAt ?? b.createdAt;
      return bDate.compareTo(aDate);
    });

    return userTasks;
  }

  TaskModel? getTask(String taskId, String userId) {
    if (userId.isEmpty || taskId.isEmpty) return null;
    final key = _getUserTaskKey(taskId, userId);
    final taskMap = _tasksBox.get(key);
    if (taskMap != null) {
      try {
        final task = TaskModel.fromMap(Map<String, dynamic>.from(taskMap));
        return task.isDeleted ? null : task;
      } catch (e) {
        print('Error reading task $taskId for $userId: $e');
        return null;
      }
    }
    return null;
  }

  Future<void> upsertLocal(TaskModel task, String userId) async {
    print(
      '****************** upsert task ${task.id} for ${task.isCompleted}   ',
    );
    if (userId.isEmpty || task.id.isEmpty) {
      throw ArgumentError('User ID and Task ID cannot be empty');
    }
    try {
      final key = _getUserTaskKey(task.id, userId);
      await _tasksBox.put(key, task.toMap());

      print('************* taskbox is here${_tasksBox.toMap()}');
      _changesController.add(null);
    } catch (e) {
      throw Exception('Failed to save task locally: $e');
    }
  }

  Future<void> deleteLocal(String taskId, String userId) async {
    if (userId.isEmpty || taskId.isEmpty) {
      throw ArgumentError('User ID and Task ID cannot be empty');
    }
    try {
      final key = _getUserTaskKey(taskId, userId);
      await _tasksBox.delete(key);
      _changesController.add(null);
    } catch (e) {
      throw Exception('Failed to delete task locally: $e');
    }
  }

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
    _changesController.add(null);
  }

  Future<void> enqueueOperation(OfflineOperation op) async {
    try {
      final key = '${op.userId}_${op.operationId}';
      await _opsBox.put(key, op.toMap());
      // Optionally notify about queued ops changes if UI depends on it:
      //_changesController.add(null);

      print('Operations are being enqeued here ************** ${op.task}');
    } catch (e) {
      throw Exception('Failed to enqueue operation: $e');
    }
  }

  List<OfflineOperation> getQueuedOperations(String userId) {
    if (userId.isEmpty) return [];
    final ops = <OfflineOperation>[];
    for (final key in _opsBox.keys) {
      if (key.toString().startsWith('${userId}_')) {
        try {
          final opMap = _opsBox.get(key);
          if (opMap != null) {
            print(
              'Operations are being fetched here before ************** $opMap',
            );
            ops.add(OfflineOperation.fromMap(Map<String, dynamic>.from(opMap)));
            print(
              'Operations are being fetched here after ************** ${ops.map((op) => op.task)} and length is ${ops.length}',
            );
          }
        } catch (e) {
          print('Error reading operation for key $key: $e');
        }
      }
    }
    ops.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    // print(
    //   'Operations are being fetched here ************** ${ops.map((op) => op.task)}',
    // );
    return ops;
  }

  Future<void> removeOperation(String operationId, String userId) async {
    final key = '${userId}_$operationId';
    await _opsBox.delete(key);
  }

  /// Optional: call when shutting down app (closing the repo)
  Future<void> dispose() async {
    await _changesController.close();
  }

  Future<void> clearQueuedOperations(String userId) async {
    if (userId.isEmpty) return;
    final keysToDelete = <String>[];
    for (final key in _opsBox.keys) {
      if (key.toString().startsWith('${userId}_')) {
        keysToDelete.add(key.toString());
      }
    }
    for (final key in keysToDelete) {
      await _opsBox.delete(key);
    }
  }
}
