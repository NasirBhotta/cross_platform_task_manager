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
  final String? message;
  const TaskLoading({this.message});

  @override
  List<Object?> get props => [message];
}

class TaskLoaded extends TaskState {
  final List<TaskModel> tasks;
  final bool isRefreshing;
  final String? searchQuery;
  final TaskFilter? activeFilter;
  final bool hasMore;

  const TaskLoaded(
    this.tasks, {
    this.isRefreshing = false,
    this.searchQuery,
    this.activeFilter,
    this.hasMore = false,
  });

  @override
  List<Object?> get props => [
    tasks,
    isRefreshing,
    searchQuery,
    activeFilter,
    hasMore,
  ];

  TaskLoaded copyWith({
    List<TaskModel>? tasks,
    bool? isRefreshing,
    String? searchQuery,
    TaskFilter? activeFilter,
    bool? hasMore,
  }) {
    return TaskLoaded(
      tasks ?? this.tasks,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      searchQuery: searchQuery ?? this.searchQuery,
      activeFilter: activeFilter ?? this.activeFilter,
      hasMore: hasMore ?? this.hasMore,
    );
  }
}

class TaskFailure extends TaskState {
  final String message;
  final TaskErrorType errorType;
  final bool canRetry;

  const TaskFailure(
    this.message, {
    this.errorType = TaskErrorType.general,
    this.canRetry = true,
  });

  @override
  List<Object?> get props => [message, errorType, canRetry];
}

class TaskOperationSuccess extends TaskState {
  final String message;
  final TaskOperationType operationType;
  final List<TaskModel> tasks;

  const TaskOperationSuccess(this.message, this.operationType, this.tasks);

  @override
  List<Object?> get props => [message, operationType, tasks];
}

class TaskSyncing extends TaskState {
  final List<TaskModel> tasks;
  final String syncMessage;

  const TaskSyncing(this.tasks, this.syncMessage);

  @override
  List<Object?> get props => [tasks, syncMessage];
}

// Enhanced enums for better error handling and operation tracking
enum TaskErrorType {
  general,
  network,
  authentication,
  validation,
  notFound,
  permission,
  storage,
}

enum TaskOperationType { add, update, delete, toggle, sync }

// Import TaskFilter from task_event.dart
enum TaskFilter { all, completed, pending, today, overdue, highPriority }
