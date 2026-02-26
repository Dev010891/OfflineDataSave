import 'package:project/domain/entities/todo_item.dart';

abstract class TodoRepository {
  Stream<List<TodoItem>> watchTodos();
  Future<void> addTodo(TodoItem item);
  Future<void> updateTodo(TodoItem item);
  Future<void> deleteTodo(String id);
  Future<void> sync();
}
