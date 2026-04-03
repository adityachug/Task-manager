import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/task.dart';
import '../models/task_status.dart';

class DraftTask {
  final String? id;
  final String title;
  final String description;
  final DateTime dueDate;
  final TaskStatus status;
  final String? blockedById;

  DraftTask({
    this.id,
    this.title = '',
    this.description = '',
    required this.dueDate,
    this.status = TaskStatus.todo,
    this.blockedById,
  });

  DraftTask copyWith({
    String? id,
    String? title,
    String? description,
    DateTime? dueDate,
    TaskStatus? status,
    String? blockedById,
  }) {
    return DraftTask(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      dueDate: dueDate ?? this.dueDate,
      status: status ?? this.status,
      blockedById: blockedById ?? this.blockedById,
    );
  }

  Task toTask() {
    return Task(
      id: id ?? '',
      title: title,
      description: description,
      dueDate: dueDate,
      status: status,
      blockedById: blockedById,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }
}

class DraftNotifier extends StateNotifier<DraftTask> {
  DraftNotifier() : super(DraftTask(dueDate: DateTime.now().add(const Duration(days: 1))));

  void setTitle(String title) {
    state = state.copyWith(title: title);
  }

  void setDescription(String description) {
    state = state.copyWith(description: description);
  }

  void setDueDate(DateTime dueDate) {
    state = state.copyWith(dueDate: dueDate);
  }

  void setStatus(TaskStatus status) {
    state = state.copyWith(status: status);
  }

  void setBlockedById(String? blockedById) {
    state = state.copyWith(blockedById: blockedById);
  }

  void setFromTask(Task task) {
    state = DraftTask(
      id: task.id,
      title: task.title,
      description: task.description,
      dueDate: task.dueDate,
      status: task.status,
      blockedById: task.blockedById,
    );
  }

  void reset() {
    state = DraftTask(dueDate: DateTime.now().add(const Duration(days: 1)));
  }
}

final draftProvider = StateNotifierProvider<DraftNotifier, DraftTask>((ref) {
  return DraftNotifier();
});
