import 'dart:async';
import 'package:project/domain/entities/todo_item.dart';
import 'package:project/domain/repositories/todo_repository.dart';
import 'package:project/data/datasources/local/database.dart';
import 'package:project/data/datasources/remote/remote_api.dart';

class TodoRepositoryImpl implements TodoRepository {
  final AppDatabase localDb;
  final RemoteApi remoteApi;

  TodoRepositoryImpl({required this.localDb, required this.remoteApi});

  @override
  Stream<List<TodoItem>> watchTodos() {
    return localDb.watchTodos().map(
      (todos) => todos
          .map(
            (t) => TodoItem(
              id: t.id,
              title: t.title,
              description: t.description,
              updatedAt: t.updatedAt,
              isDeleted: t.isDeleted,
            ),
          )
          .toList(),
    );
  }

  @override
  Future<void> addTodo(TodoItem item) async {
    await localDb.upsertTodo(
      Todo(
        id: item.id,
        title: item.title,
        description: item.description,
        updatedAt: item.updatedAt,
        isDeleted: item.isDeleted,
      ),
    );
  }

  @override
  Future<void> updateTodo(TodoItem item) async {
    await localDb.upsertTodo(
      Todo(
        id: item.id,
        title: item.title,
        description: item.description,
        updatedAt: item.updatedAt,
        isDeleted: item.isDeleted,
      ),
    );
  }

  @override
  Future<void> deleteTodo(String id) async {
    await localDb.markAsDeleted(id);
  }

  @override
  Future<void> sync() async {
    try {
      // 1. Push local changes
      final changes = await localDb.getUnsyncedChanges();
      if (changes.isNotEmpty) {
        final todoIds = changes.map((c) => c.entityId).toSet();
        final itemsToPush = <TodoItem>[];

        for (var id in todoIds) {
          final local = await localDb.getTodoById(id);
          if (local != null) {
            itemsToPush.add(
              TodoItem(
                id: local.id,
                title: local.title,
                description: local.description,
                updatedAt: local.updatedAt,
                isDeleted: local.isDeleted,
              ),
            );
          }
        }

        await remoteApi.pushChanges(itemsToPush);
        await localDb.deleteTodosByIds(todoIds.toList());
        await localDb.clearChangeLogs();
      }

      // 2. Reconciliation Push (Local changes not in remote)
      // Note: We've removed the Pull logic because offline data is deleted after sync.
      final allRemote = await remoteApi.fetchAll();
      final allLocal = await localDb.getAllTodos();
      final itemsToReconcile = <TodoItem>[];

      for (var local in allLocal) {
        final remote = allRemote.where((r) => r.id == local.id).firstOrNull;

        // If local is newer than remote OR doesn't exist on remote (and not deleted locally)
        if (remote == null) {
          if (!local.isDeleted) {
            itemsToReconcile.add(
              TodoItem(
                id: local.id,
                title: local.title,
                description: local.description,
                updatedAt: local.updatedAt,
                isDeleted: local.isDeleted,
              ),
            );
          }
        } else if (local.updatedAt.isAfter(remote.updatedAt)) {
          itemsToReconcile.add(
            TodoItem(
              id: local.id,
              title: local.title,
              description: local.description,
              updatedAt: local.updatedAt,
              isDeleted: local.isDeleted,
            ),
          );
        }
      }

      if (itemsToReconcile.isNotEmpty) {
        await remoteApi.pushChanges(itemsToReconcile);
        final reconciledIds = itemsToReconcile.map((e) => e.id).toList();
        await localDb.deleteTodosByIds(reconciledIds);
      }
    } catch (e) {
      print('Sync failed: $e');
      rethrow;
    }
  }
}
