import 'package:uuid/uuid.dart';
import 'package:project/data/datasources/local/database.dart';
import 'package:project/data/datasources/remote/remote_api.dart';
import 'package:project/data/repositories/todo_repository_impl.dart';
import 'package:project/domain/entities/todo_item.dart';

void main() async {
  print('--- Starting Sync Core Verification ---');

  final localDb = AppDatabase();
  final remoteApi = RemoteApi();
  final repository = TodoRepositoryImpl(localDb: localDb, remoteApi: remoteApi);

  const uuid = Uuid();

  // 1. Create local item while offline
  print('\nStep 1: Creating item locally (Offline)');
  remoteApi.isOnline = false;
  final id1 = uuid.v4();
  final item1 = TodoItem(
    id: id1,
    title: 'Offline Task',
    description: 'Created while offline',
    updatedAt: DateTime.now(),
  );

  await repository.addTodo(item1);
  print('Item added locally matching ID: $id1');

  // 2. Try to sync while offline
  print('\nStep 2: Attempting sync while offline');
  try {
    await repository.sync();
  } catch (e) {
    print('Sync failed as expected: $e');
  }

  // 3. Go online and sync
  print('\nStep 3: Going online and syncing');
  remoteApi.isOnline = true;
  await repository.sync();
  print('Sync completed');

  final remoteItems = await remoteApi.fetchAll();
  print('Remote items count: ${remoteItems.length}');
  if (remoteItems.any((e) => e.id == id1)) {
    print('SUCCESS: Local item pushed to remote');
  }

  // 4. Simulate Remote change
  print('\nStep 4: Simulating remote change');
  final remoteItem = remoteItems.first.copyWith(
    title: 'Updated from Remote',
    updatedAt: DateTime.now().add(const Duration(seconds: 1)),
  );
  await remoteApi.pushChanges([remoteItem]);
  print('Remote item updated');

  await repository.sync();
  print('Sync completed');

  // Check local
  final localTodos = await localDb.getAllTodos();
  final pulled = localTodos.firstWhere((e) => e.id == id1);
  print('Local item title: ${pulled.title}');
  if (pulled.title == 'Updated from Remote') {
    print('SUCCESS: Remote change pulled to local');
  }

  // 5. Conflict Resolution (Last Write Wins)
  print('\nStep 5: Testing LWW Conflict Resolution');

  // Local update (older)
  final localUpdate = TodoItem(
    id: id1,
    title: 'Local Update (Older)',
    description: 'Description',
    updatedAt: DateTime.now(),
  );
  await repository.updateTodo(localUpdate);

  // Remote update (newer)
  final remoteUpdate = TodoItem(
    id: id1,
    title: 'Remote Update (Newer)',
    description: 'Description',
    updatedAt: DateTime.now().add(const Duration(minutes: 5)),
  );
  await remoteApi.pushChanges([remoteUpdate]);
  print('Local updated (older), Remote updated (newer)');

  await repository.sync();
  print('Sync completed');

  final finalLocal = await localDb.getTodoById(id1);
  print('Final Local Title: ${finalLocal?.title}');
  if (finalLocal?.title == 'Remote Update (Newer)') {
    print('SUCCESS: LWW resolved conflict in favor of newer (remote)');
  }

  print('\n--- Verification Finished ---');
  await localDb.close();
}
