import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
  static const String _titleKey = 'task_draft_title';
  static const String _descriptionKey = 'task_draft_description';

  DraftNotifier() : super(DraftTask(dueDate: DateTime.now().add(const Duration(days: 1))));

  void setTitle(String title, {bool saveDraft = false}) {
    state = state.copyWith(title: title);
    if (saveDraft) _saveDraft(title, state.description);
  }

  void setDescription(String description, {bool saveDraft = false}) {
    state = state.copyWith(description: description);
    if (saveDraft) _saveDraft(state.title, description);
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
    _clearDraft();
    state = DraftTask(dueDate: DateTime.now().add(const Duration(days: 1)));
  }

  Future<void> loadDraft() async {
    final prefs = await SharedPreferences.getInstance();
    final title = prefs.getString(_titleKey) ?? '';
    final description = prefs.getString(_descriptionKey) ?? '';
    if (title.isNotEmpty || description.isNotEmpty) {
      state = state.copyWith(title: title, description: description);
    }
  }

  Future<void> _saveDraft(String title, String description) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_titleKey, title);
    await prefs.setString(_descriptionKey, description);
  }

  Future<void> _clearDraft() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_titleKey);
    await prefs.remove(_descriptionKey);
  }

  Future<void> clearDraft() async {
    await _clearDraft();
  }
}

final draftProvider = StateNotifierProvider<DraftNotifier, DraftTask>((ref) {
  return DraftNotifier();
});
