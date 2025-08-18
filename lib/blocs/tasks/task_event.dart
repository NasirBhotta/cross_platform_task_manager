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

class ClearData extends TaskEvent {
  final String? uid;
  const ClearData(this.uid);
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

/// New event: dispatched when remote repo emits an updated tasks list.
/// The TaskBloc will handle this event inside a proper event handler
/// so it's safe to call emit(...) there.
class RemoteTasksReceived extends TaskEvent {
  final List<TaskModel> tasks;
  const RemoteTasksReceived(this.tasks);

  @override
  List<Object?> get props => [tasks];
}
