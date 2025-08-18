import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../repositories/local_task_repository.dart';
import '../repositories/task_repository.dart';

enum SyncStatus { idle, syncing, success, failed, noConnection }

class SyncResult {
  final SyncStatus status;
  final String? message;
  final int operationsProcessed;
  final int operationsFailed;

  const SyncResult({
    required this.status,
    this.message,
    this.operationsProcessed = 0,
    this.operationsFailed = 0,
  });
}

class SyncService {
  final LocalTaskRepository localRepo;
  final TaskRepository remoteRepo;
  StreamSubscription<List<ConnectivityResult>>? _connSub;
  final StreamController<SyncResult> _syncController =
      StreamController<SyncResult>.broadcast();

  bool _isInitialized = false;
  bool _isSyncing = false;
  String? _currentUserId;

  SyncService({required this.localRepo, required this.remoteRepo});

  // Stream to listen to sync status updates
  Stream<SyncResult> get syncStream => _syncController.stream;

  Future<void> start() async {
    if (_isInitialized) return;

    try {
      // Check initial connectivity
      final results = await Connectivity().checkConnectivity();
      final hasNet = _hasNetworkConnection(results);

      if (!hasNet) {
        _syncController.add(const SyncResult(status: SyncStatus.noConnection));
      }

      // Listen for connectivity changes
      _connSub = Connectivity().onConnectivityChanged.listen(
        (resultList) async {
          final hasNet = _hasNetworkConnection(resultList);

          if (hasNet && _currentUserId != null && !_isSyncing) {
            await applyQueuedOperations(_currentUserId!);
          } else if (!hasNet) {
            _syncController.add(
              const SyncResult(status: SyncStatus.noConnection),
            );
          }
        },
        onError: (error) {
          print('Connectivity stream error: $error');
        },
      );

      _isInitialized = true;
    } catch (e) {
      print('Failed to start sync service: $e');
      _syncController.add(
        SyncResult(
          status: SyncStatus.failed,
          message: 'Failed to initialize sync service: $e',
        ),
      );
    }
  }

  Future<void> dispose() async {
    await _connSub?.cancel();
    await _syncController.close();
    _isInitialized = false;
    _isSyncing = false;
    _currentUserId = null;
  }

  // Set the current user for sync operations
  void setCurrentUser(String userId) {
    _currentUserId = userId;
  }

  // Clear current user (on logout)
  void clearCurrentUser() {
    _currentUserId = null;
  }

  // Check if device has network connection
  bool _hasNetworkConnection(List<ConnectivityResult> results) {
    return results.isNotEmpty &&
        !results.every((result) => result == ConnectivityResult.none);
  }

  // Apply queued operations for a specific user
  Future<SyncResult> applyQueuedOperations(String userId) async {
    if (userId.isEmpty) {
      return const SyncResult(
        status: SyncStatus.failed,
        message: 'User ID is required for sync',
      );
    }

    if (_isSyncing) {
      return const SyncResult(
        status: SyncStatus.failed,
        message: 'Sync already in progress',
      );
    }

    _isSyncing = true;
    _currentUserId = userId;

    try {
      // Check connectivity first
      final connectivity = await Connectivity().checkConnectivity();
      if (!_hasNetworkConnection(connectivity)) {
        _isSyncing = false;
        const result = SyncResult(status: SyncStatus.noConnection);
        _syncController.add(result);
        return result;
      }

      // Emit syncing status
      _syncController.add(const SyncResult(status: SyncStatus.syncing));

      // Get queued operations for the user
      final operations = localRepo.getQueuedOperations(userId);

      if (operations.isEmpty) {
        _isSyncing = false;
        const result = SyncResult(
          status: SyncStatus.success,
          message: 'No operations to sync',
        );
        _syncController.add(result);
        return result;
      }

      int processed = 0;
      int failed = 0;
      final List<String> failedOperationIds = [];

      // Process operations in order
      for (final op in operations) {
        try {
          await _processOperation(op, userId);
          processed++;

          // Remove successful operation from queue
          await localRepo.removeOperation(op.operationId!, userId);
        } catch (e) {
          failed++;
          failedOperationIds.add(op.operationId!);
          print('Failed to sync operation ${op.operationId}: $e');

          // For critical errors, stop processing
          if (e.toString().contains('authentication') ||
              e.toString().contains('permission')) {
            break;
          }
        }
      }

      _isSyncing = false;

      final result = SyncResult(
        status: failed == 0 ? SyncStatus.success : SyncStatus.failed,
        message:
            failed == 0
                ? 'Successfully synced $processed operations'
                : 'Synced $processed operations, $failed failed',
        operationsProcessed: processed,
        operationsFailed: failed,
      );

      _syncController.add(result);
      return result;
    } catch (e) {
      _isSyncing = false;
      final result = SyncResult(
        status: SyncStatus.failed,
        message: 'Sync failed: ${e.toString()}',
      );
      _syncController.add(result);
      return result;
    }
  }

  // Process a single operation
  Future<void> _processOperation(OfflineOperation op, String userId) async {
    switch (op.type) {
      case OfflineOpType.add:
        await remoteRepo.addTask(op.task, userId);
        break;
      case OfflineOpType.update:
        await remoteRepo.updateTask(op.task, userId);
        break;
      case OfflineOpType.delete:
        await remoteRepo.deleteTask(op.task.id, userId);
        break;
    }
  }

  // Force sync for current user
  Future<SyncResult> forceSyncCurrentUser() async {
    if (_currentUserId == null) {
      return const SyncResult(
        status: SyncStatus.failed,
        message: 'No current user set for sync',
      );
    }
    return await applyQueuedOperations(_currentUserId!);
  }

  // Check if sync is needed for a user
  bool hasPendingOperations(String userId) {
    if (userId.isEmpty) return false;
    return localRepo.getPendingOperationsCount(userId) > 0;
  }

  // Get sync statistics for a user
  Map<String, dynamic> getSyncStats(String userId) {
    if (userId.isEmpty) {
      return {
        'pendingOperations': 0,
        'isSyncing': false,
        'lastSyncStatus': 'unknown',
      };
    }

    return {
      'pendingOperations': localRepo.getPendingOperationsCount(userId),
      'isSyncing': _isSyncing,
      'lastSyncStatus': _isSyncing ? 'syncing' : 'idle',
    };
  }

  // Retry failed operations for a user
  Future<SyncResult> retryFailedOperations(String userId) async {
    if (userId.isEmpty) {
      return const SyncResult(
        status: SyncStatus.failed,
        message: 'User ID is required',
      );
    }

    // This will retry all queued operations
    return await applyQueuedOperations(userId);
  }

  // Clear all pending operations for a user (use with caution)
  Future<void> clearPendingOperations(String userId) async {
    if (userId.isEmpty) return;

    final operations = localRepo.getQueuedOperations(userId);
    for (final op in operations) {
      await localRepo.removeOperation(op.operationId!, userId);
    }
  }
}
