import 'package:equatable/equatable.dart';
import '../../models/task.dart';

abstract class TaskEvent extends Equatable {
  const TaskEvent();

  @override
  List<Object?> get props => [];
}

class LoadTasks extends TaskEvent {
  final String uid;
  const LoadTasks(this.uid);

  @override
  List<Object?> get props => [uid];
}

class AddTask extends TaskEvent {
  final TaskModel task;
  const AddTask(this.task);

  @override
  List<Object?> get props => [task];
}

class UpdateTask extends TaskEvent {
  final TaskModel task;
  const UpdateTask(this.task);

  @override
  List<Object?> get props => [task];
}

class DeleteTask extends TaskEvent {
  final String taskId;
  const DeleteTask(this.taskId);

  @override
  List<Object?> get props => [taskId];
}

class ToggleComplete extends TaskEvent {
  final String taskId;
  final bool isCompleted;
  const ToggleComplete(this.taskId, this.isCompleted);

  @override
  List<Object?> get props => [taskId, isCompleted];
}

class SyncTasks extends TaskEvent {
  const SyncTasks();

  @override
  List<Object?> get props => [];
}

class ClearTasks extends TaskEvent {
  const ClearTasks();

  @override
  List<Object?> get props => [];
}

// New events for enhanced functionality
class RefreshTasks extends TaskEvent {
  final String uid;
  const RefreshTasks(this.uid);

  @override
  List<Object?> get props => [uid];
}

class SearchTasks extends TaskEvent {
  final String query;
  final String uid;
  const SearchTasks(this.query, this.uid);

  @override
  List<Object?> get props => [query, uid];
}

class FilterTasks extends TaskEvent {
  final TaskFilter filter;
  final String uid;
  const FilterTasks(this.filter, this.uid);

  @override
  List<Object?> get props => [filter, uid];
}

// Task filtering options
enum TaskFilter { all, completed, pending, today, overdue, highPriority }
