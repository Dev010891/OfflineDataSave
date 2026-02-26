import 'dart:math';
import 'package:project/domain/entities/todo_item.dart';

class RemoteApi {
  // Simulating remote storage
  final Map<String, TodoItem> _remoteDb = {};
  bool isOnline = true;

  Future<List<TodoItem>> fetchAll() async {
    await _simulateNetwork();
    final items = _remoteDb.values.where((e) => !e.isDeleted).toList();
    items.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return items;
  }

  Future<void> pushChanges(List<TodoItem> items) async {
    await _simulateNetwork();
    for (var item in items) {
      // Last Write Wins logic on server side
      final existing = _remoteDb[item.id];
      if (existing == null || item.updatedAt.isAfter(existing.updatedAt)) {
        _remoteDb[item.id] = item;
      }
    }
  }

  Future<List<TodoItem>> pullChanges(DateTime lastSync) async {
    await _simulateNetwork();
    return _remoteDb.values
        .where((e) => e.updatedAt.isAfter(lastSync))
        .toList();
  }

  Future<void> _simulateNetwork() async {
    if (!isOnline) throw Exception('No network');
    await Future.delayed(Duration(milliseconds: 200 + Random().nextInt(500)));
    // if (Random().nextDouble() < 0.1) throw Exception('Simulated network error');
  }
}
