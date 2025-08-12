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

  TaskBloc({
    required this.taskRepository,
    required this.localTaskRepository,
    required this.syncService,
  }) : super(TaskInitial()) {
    on<LoadTasks>(_onLoad);
    on<AddTask>(_onAdd);
    on<UpdateTask>(_onUpdate);
    on<DeleteTask>(_onDelete);
    on<ToggleComplete>(_onToggle);
    on<SyncTasks>(_onSync);
  }

  Future<void> _onLoad(LoadTasks event, Emitter<TaskState> emit) async {
    emit(TaskLoading());
    try {
      final local = localTaskRepository.getAllTasks();
      emit(TaskLoaded(local));
      await _remoteSub?.cancel();
      _remoteSub = taskRepository.watchTasks().listen((remoteTasks) async {
        for (final t in remoteTasks) {
          await localTaskRepository.upsertLocal(t);
        }
        add(SyncTasks());
        emit(TaskLoaded(localTaskRepository.getAllTasks()));
      });
    } catch (e) {
      emit(TaskFailure(e.toString()));
    }
  }

  Future<void> _onAdd(AddTask event, Emitter<TaskState> emit) async {
    final task = event.task;
    await localTaskRepository.upsertLocal(task);
    await localTaskRepository.enqueueOperation(
      OfflineOperation(
        type: OfflineOpType.add,
        task: task,
        timestamp: DateTime.now(),
      ),
    );
    emit(TaskLoaded(localTaskRepository.getAllTasks()));
  }

  Future<void> _onUpdate(UpdateTask event, Emitter<TaskState> emit) async {
    final task = event.task;
    await localTaskRepository.upsertLocal(task);
    await localTaskRepository.enqueueOperation(
      OfflineOperation(
        type: OfflineOpType.update,
        task: task,
        timestamp: DateTime.now(),
      ),
    );
    emit(TaskLoaded(localTaskRepository.getAllTasks()));
  }

  Future<void> _onDelete(DeleteTask event, Emitter<TaskState> emit) async {
    await localTaskRepository.deleteLocal(event.taskId);
    await localTaskRepository.enqueueOperation(
      OfflineOperation(
        type: OfflineOpType.delete,
        task: TaskModel(
          id: event.taskId,
          title: '',
          description: '',
          createdAt: DateTime.now(),
        ),
        timestamp: DateTime.now(),
      ),
    );
    emit(TaskLoaded(localTaskRepository.getAllTasks()));
  }

  Future<void> _onToggle(ToggleComplete event, Emitter<TaskState> emit) async {
    final current =
        (state is TaskLoaded)
            ? (state as TaskLoaded).tasks
            : localTaskRepository.getAllTasks();
    final idx = current.indexWhere((t) => t.id == event.taskId);
    if (idx >= 0) {
      final updated = current[idx].copyWith(
        isCompleted: event.isCompleted,
        updatedAt: DateTime.now(),
      );
      await localTaskRepository.upsertLocal(updated);
      await localTaskRepository.enqueueOperation(
        OfflineOperation(
          type: OfflineOpType.update,
          task: updated,
          timestamp: DateTime.now(),
        ),
      );
      emit(TaskLoaded(localTaskRepository.getAllTasks()));
    }
  }

  Future<void> _onSync(SyncTasks event, Emitter<TaskState> emit) async {
    await syncService.applyQueuedOperations();
  }

  @override
  Future<void> close() async {
    await _remoteSub?.cancel();
    return super.close();
  }
}
