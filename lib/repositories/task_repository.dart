import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get_it/get_it.dart';
import '../models/task.dart';
import '../services/firebase_service.dart';

abstract class TaskRepository {
  Stream<List<TaskModel>> watchTasks(String uid);
  Future<List<TaskModel>> fetchTasks(String uid);
  Future<void> addTask(TaskModel task, String uid);
  Future<void> updateTask(TaskModel task, String uid);
  Future<void> deleteTask(String taskId, String uid);
}

class FirebaseTaskRepository implements TaskRepository {
  final FirebaseService _firebase = GetIt.instance<FirebaseService>();

  CollectionReference<Map<String, dynamic>> _taskCollection(String uid) =>
      _firebase.firestore.collection('users').doc(uid).collection('tasks');

  @override
  Stream<List<TaskModel>> watchTasks(String uid) {
    if (uid.isEmpty) {
      return const Stream.empty();
    }
    return _taskCollection(uid)
        .where('isDeleted', isEqualTo: false)
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((d) {
                final data = d.data();
                data['id'] = d.id;
                return TaskModel.fromMap(_fromFirestore(data));
              }).toList(),
        );
  }

  @override
  Future<List<TaskModel>> fetchTasks(String uid) async {
    if (uid.isEmpty) return [];
    final q =
        await _taskCollection(uid)
            .where('isDeleted', isEqualTo: false)
            .orderBy('updatedAt', descending: true)
            .get();
    return q.docs.map((d) {
      final data = d.data();
      data['id'] = d.id;
      return TaskModel.fromMap(_fromFirestore(data));
    }).toList();
  }

  @override
  Future<void> addTask(TaskModel task, String uid) async {
    if (uid.isEmpty) throw Exception('User not authenticated');
    final map = _toFirestore(
      task.copyWith(updatedAt: DateTime.now(), createdAt: DateTime.now()),
    );
    // Remove the id from the map since Firestore will generate it
    map.remove('id');
    await _taskCollection(uid).add(map);
  }

  @override
  Future<void> updateTask(TaskModel task, String uid) async {
    if (uid.isEmpty) throw Exception('User not authenticated');
    if (task.id.isEmpty) throw Exception('Task ID is required for update');

    final map = _toFirestore(task.copyWith(updatedAt: DateTime.now()));
    map.remove('id'); // Remove id from the data to be stored
    await _taskCollection(uid).doc(task.id).set(map, SetOptions(merge: true));
  }

  @override
  Future<void> deleteTask(String taskId, String uid) async {
    if (uid.isEmpty) throw Exception('User not authenticated');
    if (taskId.isEmpty) throw Exception('Task ID is required');

    await _taskCollection(uid).doc(taskId).set({
      'isDeleted': true,
      'updatedAt': DateTime.now().toIso8601String(),
    }, SetOptions(merge: true));
  }

  Map<String, dynamic> _toFirestore(TaskModel task) {
    final map = task.toMap();
    // Ensure all DateTime fields are properly converted to ISO strings
    if (map['createdAt'] is DateTime) {
      map['createdAt'] = (map['createdAt'] as DateTime).toIso8601String();
    }
    if (map['updatedAt'] is DateTime) {
      map['updatedAt'] = (map['updatedAt'] as DateTime).toIso8601String();
    }
    if (map['dueDate'] is DateTime) {
      map['dueDate'] = (map['dueDate'] as DateTime).toIso8601String();
    }
    if (map['reminderAt'] is DateTime) {
      map['reminderAt'] = (map['reminderAt'] as DateTime).toIso8601String();
    }
    return map;
  }

  Map<String, dynamic> _fromFirestore(Map<String, dynamic> map) {
    return map;
  }
}
