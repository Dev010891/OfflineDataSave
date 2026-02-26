import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'injection_container.dart' as di;
import 'presentation/providers/todo_provider.dart';
import 'presentation/pages/storage_viewer_page.dart';
import 'domain/entities/todo_item.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await di.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) =>
          TodoProvider(repository: di.sl(), remoteApi: di.sl()),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'SyncCore Demo',
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.deepPurple,
            brightness: Brightness.dark,
          ),
        ),
        home: const HomePage(),
      ),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TodoProvider>();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: const Color(0xFF0F0F1A),
        appBar: AppBar(
          title: const Text(
            'SyncCore Demo',
            style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2),
          ),
          backgroundColor: Colors.transparent,
          elevation: 0,
          actions: [
            Row(
              children: [
                Icon(
                  provider.isOnline ? Icons.wifi : Icons.wifi_off,
                  color: provider.isOnline
                      ? Colors.greenAccent
                      : Colors.redAccent,
                ),
                Switch(
                  value: provider.isOnline,
                  onChanged: (_) => provider.toggleOnline(),
                  activeThumbColor: Colors.greenAccent,
                ),
              ],
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(
                Icons.storage_outlined,
                color: Colors.cyanAccent,
              ),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const StorageViewerPage(),
                ),
              ),
              tooltip: 'View Local Storage',
            ),
            const SizedBox(width: 8),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.cloud_outlined), text: 'Online Data'),
              Tab(icon: Icon(Icons.storage_outlined), text: 'Offline Data'),
            ],
            indicatorColor: Colors.deepPurpleAccent,
            labelColor: Colors.deepPurpleAccent,
            unselectedLabelColor: Colors.white54,
          ),
        ),
        body: Column(
          children: [
            _buildStatusBanner(context, provider),
            Expanded(
              child: TabBarView(
                children: [
                  // Online List
                  _buildList(
                    context,
                    provider.onlineTodos,
                    'No online data synced yet.',
                    isOnlineTab: true,
                  ),
                  // Offline List
                  _buildList(
                    context,
                    provider.todos,
                    'No local tasks yet.\nAdd something or sync!',
                    isOnlineTab: false,
                  ),
                ],
              ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _showAddTodoDialog(context),
          label: const Text('New Task'),
          icon: const Icon(Icons.add),
          backgroundColor: Colors.deepPurpleAccent,
        ),
        bottomNavigationBar: _buildBottomBar(context, provider),
      ),
    );
  }

  Widget _buildList(
    BuildContext context,
    List<TodoItem> items,
    String emptyMessage, {
    required bool isOnlineTab,
  }) {
    if (items.isEmpty) {
      return Center(
        child: Text(
          emptyMessage,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white54, fontSize: 18),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return _TodoCard(item: item, isOnline: isOnlineTab);
      },
    );
  }

  Widget _buildStatusBanner(BuildContext context, TodoProvider provider) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: provider.isOnline
            ? Colors.greenAccent.withOpacity(0.1)
            : Colors.redAccent.withOpacity(0.1),
        border: Border(
          bottom: BorderSide(
            color: provider.isOnline ? Colors.greenAccent : Colors.redAccent,
            width: 0.5,
          ),
        ),
      ),
      child: Text(
        provider.isOnline
            ? '● Online Mode'
            : '○ Offline Mode (Local Storage Only)',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: provider.isOnline ? Colors.greenAccent : Colors.redAccent,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context, TodoProvider provider) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: Color(0xFF161625),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      child: SafeArea(
        child: ElevatedButton(
          onPressed: provider.isSyncing ? null : () => provider.sync(),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.deepPurpleAccent,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (provider.isSyncing)
                const SpinKitRing(color: Colors.white, size: 20, lineWidth: 2)
              else
                const Icon(Icons.sync),
              const SizedBox(width: 12),
              Text(
                provider.isSyncing ? 'Synchronizing...' : 'Sync Now',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddTodoDialog(BuildContext context) {
    final titleController = TextEditingController();
    final descController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1F1F30),
        title: const Text('Add New Task'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              decoration: const InputDecoration(labelText: 'Title'),
              style: const TextStyle(color: Colors.white),
            ),
            TextField(
              controller: descController,
              decoration: const InputDecoration(labelText: 'Description'),
              style: const TextStyle(color: Colors.white),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              context.read<TodoProvider>().addTodo(
                titleController.text,
                descController.text,
              );
              Navigator.pop(context);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}

class _TodoCard extends StatelessWidget {
  final TodoItem item;
  final bool isOnline;
  const _TodoCard({required this.item, required this.isOnline});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF1F1F30),
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        title: Text(
          item.title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              item.description,
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 8),
            Text(
              'Last updated: ${item.updatedAt.toIso8601String().substring(11, 19)}',
              style: const TextStyle(color: Colors.white30, fontSize: 12),
            ),
          ],
        ),
        trailing: Icon(
          isOnline ? Icons.cloud_done : Icons.cloud_off,
          color: isOnline ? Colors.greenAccent : Colors.orangeAccent,
        ),
      ),
    );
  }
}
