// Domain Layer
import 'package:equatable/equatable.dart';

abstract class SyncEntity extends Equatable {
  final String id;
  final DateTime updatedAt;
  final bool isDeleted;

  const SyncEntity({
    required this.id,
    required this.updatedAt,
    this.isDeleted = false,
  });

  @override
  List<Object?> get props => [id, updatedAt, isDeleted];
}
