import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../models/task.dart';
import '../../repositories/local_task_repository.dart';
import '../../repositories/task_repository.dart';
import '../../services/sync_service.dart';
import 'task_event.dart';
import 'task_state.dart';

class TaskBloc extends Bloc<TaskEvent, TaskState> {
  final TaskRepository taskRepository;
  final LocalTaskRepository localTaskRepository;
  final SyncService syncService;
  // Add this getter to TaskBloc class
  LocalTaskRepository get getLocalTaskRepository => localTaskRepository;
  StreamSubscription? _remoteSub;
  String? _currentUserId;

  TaskBloc({
    required this.taskRepository,
    required this.localTaskRepository,
    required this.syncService,
  }) : super(const TaskInitial()) {
    on<LoadTasks>(_onLoad);
    on<RemoteTasksReceived>(_onRemoteTasksReceived); // new handler
    on<AddTask>(_onAdd);
    on<UpdateTask>(_onUpdate);
    on<DeleteTask>(_onDelete);
    on<ToggleComplete>(_onToggle);
    on<SyncTasks>(_onSync);
    on<ClearTasks>(_onClear);
    on<ClearData>(_onClearData);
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
      print('these are localTasks: $localTasks');
      emit(TaskLoaded(localTasks));

      // Cancel previous subscription (await to avoid races)
      await _remoteSub?.cancel();

      // Listen to remote changes for this specific user.
      // IMPORTANT: do NOT call emit(...) from inside the stream callback.
      // Instead dispatch a Bloc event so it can be handled inside a proper handler.
      _remoteSub = taskRepository
          .watchTasks(event.uid)
          .listen(
            (remoteTasks) {
              print('these are remoteTasks: $remoteTasks');
              add(RemoteTasksReceived(remoteTasks));
            },
            onError: (error) {
              print('Error in remote task stream: $error');
              // Keep showing local tasks; do not emit here.
            },
          );
    } catch (e) {
      emit(TaskFailure('Failed to load tasks: ${e.toString()}'));
    }
  }

  // NEW: handle remote tasks inside a proper event handler (safe to emit)
  Future<void> _onRemoteTasksReceived(
    RemoteTasksReceived event,
    Emitter<TaskState> emit,
  ) async {
    if (_currentUserId == null || _currentUserId!.isEmpty) return;

    try {
      // Persist remote tasks into local DB
      for (final task in event.tasks) {
        print(
          '****************** remote task ${task.id} for ${task.isCompleted}   ',
        );
        await localTaskRepository.upsertLocal(task, _currentUserId!);
      }

      // Trigger sync for any queued ops (safe: it's another event)
      add(const SyncTasks());

      // Now read authoritative list and emit updated UI state
      final updatedTasks = localTaskRepository.getAllTasks(_currentUserId!);
      if (!emit.isDone) emit(TaskLoaded(updatedTasks));
    } catch (e) {
      print('Error syncing remote tasks: $e');
      // Swallow the error to avoid crashing the Bloc from remote update issues.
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
    emit(const TaskUpdating());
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

      print('objects are here: $updatedTasks');
      emit(TaskLoaded(updatedTasks));
      emit(const TaskUpdated());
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

      // Trigger sync
      add(const SyncTasks());
      emit(TaskLoaded(updatedTasks));
    } catch (e) {
      emit(TaskFailure('Failed to delete task: ${e.toString()}'));
    }
  }

  Future<void> _onToggle(ToggleComplete event, Emitter<TaskState> emit) async {
    emit(const TaskLoading());
    if (_currentUserId == null || _currentUserId!.isEmpty) {
      emit(const TaskFailure('User not authenticated'));
      return;
    }

    try {
      // Fetch latest from local DB (authoritative) instead of relying solely on state list/index
      final existing = localTaskRepository.getTask(
        event.taskId,
        _currentUserId!,
      );
      if (existing == null) {
        // nothing to update
        return;
      }

      final updatedTask = existing.copyWith(
        isCompleted: event.isCompleted,
        updatedAt: DateTime.now(),
      );

      // Optimistic UI update: replace by id in current loaded list (if present)

      final tasks = localTaskRepository.getAllTasks(_currentUserId!);
      for (var t in tasks) {
        print('1-> Task: ${t.id} - ${t.title} - ${t.isCompleted}');
      }
      final newTasks =
          tasks.map((t) => t.id == updatedTask.id ? updatedTask : t).toList();

      for (var t in newTasks) {
        print('2-> Task: ${t.id} - ${t.title} - ${t.isCompleted}');
      }

      print(
        'updatedTask: ${updatedTask.id} - ${updatedTask.title} - ${updatedTask.isCompleted}',
      );
      emit(TaskLoaded(newTasks));
      // Persist locally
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

      // Trigger sync (SyncService should debounce/serialize)
      add(const SyncTasks());
    } catch (e) {
      print('Toggle failed: $e');

      // best-effort recovery: re-read tasks and emit
      if (_currentUserId != null && _currentUserId!.isNotEmpty) {
        try {
          final refreshed = localTaskRepository.getAllTasks(_currentUserId!);
          emit(TaskLoaded(refreshed));
        } catch (_) {}
      }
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

  FutureOr<void> _onClearData(ClearData event, Emitter<TaskState> emit) async {
    if (_currentUserId == null || _currentUserId!.isEmpty) {
      emit(const TaskFailure('User not authenticated'));
      return;
    }

    try {
      // 1. Local: delete tasks
      await localTaskRepository.clearUserTasks(_currentUserId!);

      // 2. Local: clear offline queue
      await localTaskRepository.clearQueuedOperations(_currentUserId!);

      // 3. Remote: delete tasks
      await taskRepository.clearAllTasks(_currentUserId!);

      // 4. Emit empty task list
      emit(const TaskLoaded([]));
    } catch (e) {
      emit(TaskFailure('Failed to clear data: $e'));
    }
  }
}
