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
}

class AddTask extends TaskEvent {
  final TaskModel task;
  const AddTask(this.task);
}

class UpdateTask extends TaskEvent {
  final TaskModel task;
  const UpdateTask(this.task);
}

class DeleteTask extends TaskEvent {
  final String taskId;
  const DeleteTask(this.taskId);
}

class ToggleComplete extends TaskEvent {
  final String taskId;
  final bool isCompleted;
  const ToggleComplete(this.taskId, this.isCompleted);
}

class SyncTasks extends TaskEvent {}
