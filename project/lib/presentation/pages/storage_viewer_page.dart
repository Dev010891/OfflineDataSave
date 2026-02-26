import 'package:flutter/material.dart';
import '../../data/datasources/local/database.dart';
import '../../injection_container.dart';

class StorageViewerPage extends StatelessWidget {
  const StorageViewerPage({super.key});

  @override
  Widget build(BuildContext context) {
    final db = sl<AppDatabase>();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: const Color(0xFF0F0F1A),
        appBar: AppBar(
          title: const Text('Local Storage Viewer'),
          backgroundColor: Colors.transparent,
          elevation: 0,
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Raw Todos'),
              Tab(text: 'Change Logs'),
            ],
            indicatorColor: Colors.cyanAccent,
            labelColor: Colors.cyanAccent,
          ),
        ),
        body: TabBarView(
          children: [
            _RawTodosList(db: db),
            _ChangeLogsList(db: db),
          ],
        ),
      ),
    );
  }
}

class _RawTodosList extends StatelessWidget {
  final AppDatabase db;
  const _RawTodosList({required this.db});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Todo>>(
      future: db.select(db.todos).get(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final todos = snapshot.data!;
        if (todos.isEmpty) {
          return const Center(
            child: Text(
              'No raw data in Todos table',
              style: TextStyle(color: Colors.white54),
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: todos.length,
          itemBuilder: (context, index) {
            final todo = todos[index];
            return Card(
              color: const Color(0xFF1F1F30),
              child: ExpansionTile(
                title: Text(
                  todo.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: Text(
                  'ID: ${todo.id}',
                  style: const TextStyle(color: Colors.white38, fontSize: 12),
                ),
                childrenPadding: const EdgeInsets.all(16),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _InfoRow(label: 'Description', value: todo.description),
                  _InfoRow(
                    label: 'Updated At',
                    value: todo.updatedAt.toIso8601String(),
                  ),
                  _InfoRow(
                    label: 'Is Deleted',
                    value: todo.isDeleted.toString(),
                    color: todo.isDeleted
                        ? Colors.redAccent
                        : Colors.greenAccent,
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _ChangeLogsList extends StatelessWidget {
  final AppDatabase db;
  const _ChangeLogsList({required this.db});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ChangeLog>>(
      future: db.getUnsyncedChanges(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final logs = snapshot.data!;
        if (logs.isEmpty) {
          return const Center(
            child: Text(
              'No change logs recorded',
              style: TextStyle(color: Colors.white54),
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: logs.length,
          itemBuilder: (context, index) {
            final log = logs[index];
            return Card(
              color: const Color(0xFF1F1F30),
              child: ListTile(
                title: Text(
                  '${log.operation} - ${log.entityType}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Entity ID: ${log.entityId}',
                      style: const TextStyle(color: Colors.white70),
                    ),
                    Text(
                      'Timestamp: ${log.timestamp.toIso8601String()}',
                      style: const TextStyle(
                        color: Colors.white38,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                leading: CircleAvatar(
                  backgroundColor: _getLogColor(log.operation),
                  child: Icon(
                    _getLogIcon(log.operation),
                    color: Colors.white,
                    size: 16,
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Color _getLogColor(String op) {
    switch (op) {
      case 'UPSERT':
        return Colors.blueAccent;
      case 'DELETE':
        return Colors.redAccent;
      default:
        return Colors.grey;
    }
  }

  IconData _getLogIcon(String op) {
    switch (op) {
      case 'UPSERT':
        return Icons.edit;
      case 'DELETE':
        return Icons.delete;
      default:
        return Icons.info;
    }
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;
  const _InfoRow({required this.label, required this.value, this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: RichText(
        text: TextSpan(
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(
                color: Colors.white54,
                fontWeight: FontWeight.bold,
              ),
            ),
            TextSpan(
              text: value,
              style: TextStyle(color: color ?? Colors.white70),
            ),
          ],
        ),
      ),
    );
  }
}
