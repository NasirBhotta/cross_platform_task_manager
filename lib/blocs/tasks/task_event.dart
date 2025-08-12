import 'package:equatable/equatable.dart';
import '../../models/task.dart';

abstract class TaskEvent extends Equatable {
  const TaskEvent();

  @override
  List<Object?> get props => [];
}

class LoadTasks extends TaskEvent {}

class AddTask extends TaskEvent {
  final TaskModel task;
  const AddTask(this.task);
}

class UpdateTask extends TaskEvent {
  final TaskModel task;
  const UpdateTask(this.task);
}

class DeleteTask extends TaskEvent {
  final String id;
  const DeleteTask(this.id);
}

class ToggleComplete extends TaskEvent {
  final String id;
  final bool isCompleted;
  const ToggleComplete(this.id, this.isCompleted);
}

class SyncTasks extends TaskEvent {}
