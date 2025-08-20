import 'package:equatable/equatable.dart';
import '../../models/task.dart';

abstract class TaskState extends Equatable {
  const TaskState();

  @override
  List<Object?> get props => [];
}

class TaskInitial extends TaskState {
  const TaskInitial();
}

class TaskLoading extends TaskState {
  const TaskLoading();
}

class TaskLoaded extends TaskState {
  final List<TaskModel> tasks;

  const TaskLoaded(this.tasks);

  @override
  List<Object?> get props => [tasks];
}

class TaskFailure extends TaskState {
  final String message;

  const TaskFailure(this.message);

  @override
  List<Object?> get props => [message];
}

class TaskUpdating extends TaskState {
  const TaskUpdating();
}

class TaskUpdated extends TaskState {
  const TaskUpdated();
}
