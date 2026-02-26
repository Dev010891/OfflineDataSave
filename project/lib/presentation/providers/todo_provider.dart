import 'package:flutter/material.dart';
import '../../domain/entities/todo_item.dart';
import '../../domain/repositories/todo_repository.dart';
import '../../data/datasources/remote/remote_api.dart';
import 'package:uuid/uuid.dart';

class TodoProvider extends ChangeNotifier {
  final TodoRepository repository;
  final RemoteApi remoteApi;

  TodoProvider({required this.repository, required this.remoteApi}) {
    _init();
  }

  List<TodoItem> _onlineTodos = [];
  List<TodoItem> get onlineTodos => _onlineTodos;

  List<TodoItem> _todos = [];
  List<TodoItem> get todos => _todos;

  bool _isSyncing = false;
  bool get isSyncing => _isSyncing;

  bool get isOnline => remoteApi.isOnline;

  void _init() {
    repository.watchTodos().listen((items) {
      _todos = items;
      notifyListeners();
    });
    // Initial sync if online (this will also fetch online todos)
    if (isOnline) {
      sync();
    }
  }

  Future<void> _fetchOnlineTodos() async {
    try {
      final remoteItems = await remoteApi.fetchAll();
      _onlineTodos = remoteItems;
      notifyListeners();
    } catch (e) {
      debugPrint('Failed to fetch online todos: $e');
    }
  }

  Future<void> addTodo(String title, String description) async {
    final newItem = TodoItem(
      id: const Uuid().v4(),
      title: title,
      description: description,
      updatedAt: DateTime.now(),
    );
    await repository.addTodo(newItem);
    // If online, we might want to trigger a sync immediately or just wait for the user
    // For "auto sync" when online, let's call sync here too if online
    if (isOnline) {
      sync();
    }
  }

  Future<void> toggleOnline() async {
    remoteApi.isOnline = !remoteApi.isOnline;
    notifyListeners();
    if (remoteApi.isOnline) {
      await sync();
      await _fetchOnlineTodos();
    }
  }

  Future<void> sync() async {
    if (_isSyncing) return;
    _isSyncing = true;
    notifyListeners();
    try {
      await repository.sync();
      // After sync, refresh online list to show what's on the "server"
      if (isOnline) {
        await _fetchOnlineTodos();
      }
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }
}
