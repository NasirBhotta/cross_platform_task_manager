import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../repositories/local_task_repository.dart';
import '../repositories/task_repository.dart';

class SyncService {
  final LocalTaskRepository localRepo;
  final TaskRepository remoteRepo;
  StreamSubscription<List<ConnectivityResult>>? _connSub;

  SyncService({required this.localRepo, required this.remoteRepo});

  Future<void> start() async {
    // Run once on start
    final results = await Connectivity().checkConnectivity();
    final hasNet =
        results.isNotEmpty && !results.contains(ConnectivityResult.none);
    if (hasNet) {
      await applyQueuedOperations();
    }
    // Then listen for changes
    _connSub = Connectivity().onConnectivityChanged.listen((resultList) async {
      final hasNet =
          resultList.isNotEmpty &&
          !resultList.contains(ConnectivityResult.none);
      if (hasNet) {
        await applyQueuedOperations();
      }
    });
  }

  Future<void> dispose() async {
    await _connSub?.cancel();
  }

  Future<void> applyQueuedOperations() async {
    final ops = localRepo.drainOperations();
    for (final op in ops) {
      switch (op.type) {
        case OfflineOpType.add:
          await remoteRepo.addTask(op.task);
          break;
        case OfflineOpType.update:
          await remoteRepo.updateTask(op.task);
          break;
        case OfflineOpType.delete:
          await remoteRepo.deleteTask(op.task.id);
          break;
      }
    }
  }
}
