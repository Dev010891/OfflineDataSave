import 'sync_entity.dart';

class TodoItem extends SyncEntity {
  final String title;
  final String description;

  const TodoItem({
    required super.id,
    required super.updatedAt,
    super.isDeleted = false,
    required this.title,
    required this.description,
  });

  TodoItem copyWith({
    String? title,
    String? description,
    DateTime? updatedAt,
    bool? isDeleted,
  }) {
    return TodoItem(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  @override
  List<Object?> get props => [id, updatedAt, isDeleted, title, description];
}
