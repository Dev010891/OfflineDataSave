import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

part 'database.g.dart';

class Todos extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get description => text()();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

class ChangeLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get entityId => text()();
  TextColumn get entityType => text()(); // e.g., 'todo'
  TextColumn get operation => text()(); // 'INSERT', 'UPDATE', 'DELETE'
  DateTimeColumn get timestamp => dateTime()();
}

@DriftDatabase(tables: [Todos, ChangeLogs])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;

  // CRUD for Todos
  Future<List<Todo>> getAllTodos() => select(todos).get();
  Stream<List<Todo>> watchTodos() =>
      (select(todos)
            ..where((t) => t.isDeleted.equals(false))
            ..orderBy([
              (t) => OrderingTerm(
                expression: t.updatedAt,
                mode: OrderingMode.desc,
              ),
            ]))
          .watch();
  Future<Todo?> getTodoById(String id) =>
      (select(todos)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<void> upsertTodo(Todo todo) async {
    await into(todos).insertOnConflictUpdate(todo);
    // Log meaningful changes for sync
    await _logChange(todo.id, 'todo', 'UPSERT');
  }

  Future<void> markAsDeleted(String id) async {
    await (update(todos)..where((t) => t.id.equals(id))).write(
      TodosCompanion(
        isDeleted: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
    await _logChange(id, 'todo', 'DELETE');
  }

  Future<void> _logChange(
    String entityId,
    String entityType,
    String operation,
  ) {
    return into(changeLogs).insert(
      ChangeLogsCompanion.insert(
        entityId: entityId,
        entityType: entityType,
        operation: operation,
        timestamp: DateTime.now(),
      ),
    );
  }

  // Sync related
  Future<List<ChangeLog>> getUnsyncedChanges() => select(changeLogs).get();
  Future<void> clearChangeLogs() => delete(changeLogs).go();

  Future<void> deleteTodosByIds(List<String> ids) {
    return (delete(todos)..where((t) => t.id.isIn(ids))).go();
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'db.sqlite'));
    return NativeDatabase(file);
  });
}
