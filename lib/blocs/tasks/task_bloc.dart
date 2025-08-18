import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../repositories/task_repository.dart';
import '../../repositories/local_task_repository.dart';
import '../../services/sync_service.dart';
import '../../models/task.dart';
import 'task_event.dart';
import 'task_state.dart';

class TaskBloc extends Bloc<TaskEvent, TaskState> {
  final TaskRepository taskRepository;
  final LocalTaskRepository localTaskRepository;
  final SyncService syncService;
  StreamSubscription? _remoteSub;
  String? _currentUserId;

  TaskBloc({
    required this.taskRepository,
    required this.localTaskRepository,
    required this.syncService,
  }) : super(const TaskInitial()) {
    on<LoadTasks>(_onLoad);
    on<AddTask>(_onAdd);
    on<UpdateTask>(_onUpdate);
    on<DeleteTask>(_onDelete);
    on<ToggleComplete>(_onToggle);
    on<SyncTasks>(_onSync);
    on<ClearTasks>(_onClear);
  }

  Future<void> _onLoad(LoadTasks event, Emitter<TaskState> emit) async {
    if (event.uid.isEmpty) {
      emit(const TaskFailure('User not authenticated'));
      return;
    }

    emit(const TaskLoading());
    _currentUserId = event.uid;

    try {
      // First load local tasks for immediate display
      final localTasks = localTaskRepository.getAllTasks(event.uid);
      emit(TaskLoaded(localTasks));

      // Cancel previous subscription
      await _remoteSub?.cancel();

      // Listen to remote changes for this specific user
      _remoteSub = taskRepository
          .watchTasks(event.uid)
          .listen(
            (remoteTasks) async {
              try {
                // Update local cache with remote tasks
                for (final task in remoteTasks) {
                  await localTaskRepository.upsertLocal(task, event.uid);
                }

                // Trigger sync to apply any pending local operations
                add(const SyncTasks());

                // Emit updated task list
                final updatedTasks = localTaskRepository.getAllTasks(event.uid);
                emit(TaskLoaded(updatedTasks));
              } catch (e) {
                // Don't emit error here, just log it
                print('Error syncing remote tasks: $e');
              }
            },
            onError: (error) {
              print('Error in remote task stream: $error');
              // Don't emit error state, keep showing local tasks
            },
          );
    } catch (e) {
      emit(TaskFailure('Failed to load tasks: ${e.toString()}'));
    }
  }

  Future<void> _onAdd(AddTask event, Emitter<TaskState> emit) async {
    if (_currentUserId == null || _currentUserId!.isEmpty) {
      emit(const TaskFailure('User not authenticated'));
      return;
    }

    try {
      final task = event.task.copyWith(
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      // Add to local storage immediately
      await localTaskRepository.upsertLocal(task, _currentUserId!);

      // Queue operation for remote sync
      await localTaskRepository.enqueueOperation(
        OfflineOperation(
          type: OfflineOpType.add,
          task: task,
          timestamp: DateTime.now(),
          userId: _currentUserId!,
        ),
      );

      // Update UI immediately
      final updatedTasks = localTaskRepository.getAllTasks(_currentUserId!);
      emit(TaskLoaded(updatedTasks));

      // Trigger sync
      add(const SyncTasks());
    } catch (e) {
      emit(TaskFailure('Failed to add task: ${e.toString()}'));
    }
  }

  Future<void> _onUpdate(UpdateTask event, Emitter<TaskState> emit) async {
    if (_currentUserId == null || _currentUserId!.isEmpty) {
      emit(const TaskFailure('User not authenticated'));
      return;
    }

    try {
      final task = event.task.copyWith(updatedAt: DateTime.now());

      // Update local storage immediately
      await localTaskRepository.upsertLocal(task, _currentUserId!);

      // Queue operation for remote sync
      await localTaskRepository.enqueueOperation(
        OfflineOperation(
          type: OfflineOpType.update,
          task: task,
          timestamp: DateTime.now(),
          userId: _currentUserId!,
        ),
      );

      // Update UI immediately
      final updatedTasks = localTaskRepository.getAllTasks(_currentUserId!);
      emit(TaskLoaded(updatedTasks));

      // Trigger sync
      add(const SyncTasks());
    } catch (e) {
      emit(TaskFailure('Failed to update task: ${e.toString()}'));
    }
  }

  Future<void> _onDelete(DeleteTask event, Emitter<TaskState> emit) async {
    if (_currentUserId == null || _currentUserId!.isEmpty) {
      emit(const TaskFailure('User not authenticated'));
      return;
    }

    try {
      // Remove from local storage immediately
      await localTaskRepository.deleteLocal(event.taskId, _currentUserId!);

      // Queue operation for remote sync
      await localTaskRepository.enqueueOperation(
        OfflineOperation(
          type: OfflineOpType.delete,
          task: TaskModel(
            id: event.taskId,
            title: '',
            description: '',
            createdAt: DateTime.now(),
            isDeleted: true,
          ),
          timestamp: DateTime.now(),
          userId: _currentUserId!,
        ),
      );

      // Update UI immediately
      final updatedTasks = localTaskRepository.getAllTasks(_currentUserId!);
      emit(TaskLoaded(updatedTasks));

      // Trigger sync
      add(const SyncTasks());
    } catch (e) {
      emit(TaskFailure('Failed to delete task: ${e.toString()}'));
    }
  }

  Future<void> _onToggle(ToggleComplete event, Emitter<TaskState> emit) async {
    if (_currentUserId == null || _currentUserId!.isEmpty) {
      emit(const TaskFailure('User not authenticated'));
      return;
    }

    try {
      final currentTasks =
          (state is TaskLoaded)
              ? (state as TaskLoaded).tasks
              : localTaskRepository.getAllTasks(_currentUserId!);

      final taskIndex = currentTasks.indexWhere((t) => t.id == event.taskId);
      if (taskIndex == -1) {
        emit(const TaskFailure('Task not found'));
        return;
      }

      final updatedTask = currentTasks[taskIndex].copyWith(
        isCompleted: event.isCompleted,
        updatedAt: DateTime.now(),
      );

      // Update local storage immediately
      await localTaskRepository.upsertLocal(updatedTask, _currentUserId!);

      // Queue operation for remote sync
      await localTaskRepository.enqueueOperation(
        OfflineOperation(
          type: OfflineOpType.update,
          task: updatedTask,
          timestamp: DateTime.now(),
          userId: _currentUserId!,
        ),
      );

      // Update UI immediately
      final updatedTasks = localTaskRepository.getAllTasks(_currentUserId!);
      emit(TaskLoaded(updatedTasks));

      // Trigger sync
      add(const SyncTasks());
    } catch (e) {
      emit(TaskFailure('Failed to toggle task: ${e.toString()}'));
    }
  }

  Future<void> _onSync(SyncTasks event, Emitter<TaskState> emit) async {
    if (_currentUserId == null || _currentUserId!.isEmpty) return;

    try {
      await syncService.applyQueuedOperations(_currentUserId!);
    } catch (e) {
      print('Sync failed: $e');
      // Don't emit error state, sync will retry later
    }
  }

  Future<void> _onClear(ClearTasks event, Emitter<TaskState> emit) async {
    await _remoteSub?.cancel();
    _currentUserId = null;
    emit(const TaskInitial());
  }

  @override
  Future<void> close() async {
    await _remoteSub?.cancel();
    return super.close();
  }
}
