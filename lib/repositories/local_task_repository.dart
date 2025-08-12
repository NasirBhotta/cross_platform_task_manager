import 'package:hive_flutter/hive_flutter.dart';
import '../models/task.dart';

enum OfflineOpType { add, update, delete }

class OfflineOperation {
  final OfflineOpType type;
  final TaskModel task;
  final DateTime timestamp;

  OfflineOperation({
    required this.type,
    required this.task,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() => {
    'type': type.name,
    'task': task.toMap(),
    'timestamp': timestamp.toIso8601String(),
  };

  factory OfflineOperation.fromMap(Map<String, dynamic> map) =>
      OfflineOperation(
        type: OfflineOpType.values.firstWhere(
          (e) => e.name == map['type'] as String,
        ),
        task: TaskModel.fromMap(Map<String, dynamic>.from(map['task'] as Map)),
        timestamp: DateTime.parse(map['timestamp'] as String),
      );
}

class LocalTaskRepository {
  static const String tasksBoxName = 'tasks_box';
  static const String opsBoxName = 'offline_ops_box';

  Future<void> init() async {
    await Hive.initFlutter();
    await Hive.openBox<Map>(tasksBoxName);
    await Hive.openBox<Map>(opsBoxName);
  }

  Box<Map> get _tasksBox => Hive.box<Map>(tasksBoxName);
  Box<Map> get _opsBox => Hive.box<Map>(opsBoxName);

  List<TaskModel> getAllTasks() {
    return _tasksBox.values
        .map((m) => TaskModel.fromMap(Map<String, dynamic>.from(m)))
        .toList();
  }

  Future<void> upsertLocal(TaskModel task) async {
    await _tasksBox.put(task.id, task.toMap());
  }

  Future<void> deleteLocal(String id) async {
    await _tasksBox.delete(id);
  }

  Future<void> enqueueOperation(OfflineOperation op) async {
    await _opsBox.add(op.toMap());
  }

  List<OfflineOperation> drainOperations() {
    final ops = _opsBox.values
        .map((m) => OfflineOperation.fromMap(Map<String, dynamic>.from(m)))
        .toList();
    _opsBox.clear();
    return ops;
  }
}
