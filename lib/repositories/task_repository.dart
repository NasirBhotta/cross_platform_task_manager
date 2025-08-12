import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get_it/get_it.dart';
import '../models/task.dart';
import '../services/firebase_service.dart';

abstract class TaskRepository {
  Stream<List<TaskModel>> watchTasks();
  Future<List<TaskModel>> fetchTasks();
  Future<void> addTask(TaskModel task);
  Future<void> updateTask(TaskModel task);
  Future<void> deleteTask(String taskId);
}

class FirebaseTaskRepository implements TaskRepository {
  final FirebaseService _firebase = GetIt.instance<FirebaseService>();

  CollectionReference<Map<String, dynamic>> _taskCollection(String uid) =>
      _firebase.firestore.collection('users').doc(uid).collection('tasks');

  String get _uid => _firebase.auth.currentUser?.uid ?? '';

  @override
  Stream<List<TaskModel>> watchTasks() {
    final uid = _uid;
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
  Future<List<TaskModel>> fetchTasks() async {
    final uid = _uid;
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
  Future<void> addTask(TaskModel task) async {
    final uid = _uid;
    final map = _toFirestore(task.copyWith(updatedAt: DateTime.now()));
    await _taskCollection(uid).add(map);
  }

  @override
  Future<void> updateTask(TaskModel task) async {
    final uid = _uid;
    final map = _toFirestore(task.copyWith(updatedAt: DateTime.now()));
    await _taskCollection(uid).doc(task.id).set(map, SetOptions(merge: true));
  }

  @override
  Future<void> deleteTask(String taskId) async {
    final uid = _uid;
    await _taskCollection(uid).doc(taskId).set({
      'isDeleted': true,
      'updatedAt': DateTime.now().toIso8601String(),
    }, SetOptions(merge: true));
  }

  Map<String, dynamic> _toFirestore(TaskModel task) {
    final map = task.toMap();
    // Store timestamps as ISO strings for consistency with local cache
    return map..remove('id');
  }

  Map<String, dynamic> _fromFirestore(Map<String, dynamic> map) {
    return map;
  }
}
