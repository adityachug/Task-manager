import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import '../models/task.dart';
import '../models/task_status.dart';
import '../core/api_client.dart';

class TaskNotifier extends StateNotifier<AsyncValue<List<Task>>> {
  final ApiClient _apiClient;

  TaskNotifier()
      : _apiClient = ApiClient(),
        super(const AsyncValue.data([]));

  Future<void> loadTasks({String? search, TaskStatus? status}) async {
    state = const AsyncValue.loading();
    try {
      final queryParameters = <String, dynamic>{};
      if (search != null && search.isNotEmpty) {
        queryParameters['search'] = search;
      }
      if (status != null) {
        queryParameters['status'] = status.name;
      }

      final response = await _apiClient.get<List<dynamic>>('/tasks', queryParameters: queryParameters);
      final tasks = (response.data as List)
          .map((json) => Task.fromJson(json as Map<String, dynamic>))
          .toList();
      state = AsyncValue.data(tasks);
    } on DioException catch (e) {
      state = AsyncValue.error(e, e.stackTrace);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> createTask(Task task) async {
    try {
      final response = await _apiClient.post<Map<String, dynamic>>('/tasks', data: task.toCreateJson());
      final createdTask = Task.fromJson(response.data!);
      final currentTasks = state.value ?? [];
      state = AsyncValue.data([createdTask, ...currentTasks]);
    } on DioException catch (e) {
      state = AsyncValue.error(e, e.stackTrace);
      rethrow;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> updateTask(String id, Task task) async {
    try {
      final response = await _apiClient.put<Map<String, dynamic>>('/tasks/$id', data: task.toUpdateJson());
      final updatedTask = Task.fromJson(response.data!);
      final currentTasks = state.value ?? [];
      final updatedList = currentTasks.map((t) => t.id == id ? updatedTask : t).toList();
      state = AsyncValue.data(updatedList);
    } on DioException catch (e) {
      state = AsyncValue.error(e, e.stackTrace);
      rethrow;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> deleteTask(String id) async {
    try {
      await _apiClient.delete('/tasks/$id');
      final currentTasks = state.value ?? [];
      final updatedList = currentTasks.where((t) => t.id != id).toList();
      state = AsyncValue.data(updatedList);
    } on DioException catch (e) {
      state = AsyncValue.error(e, e.stackTrace);
      rethrow;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }
}

final taskProvider = StateNotifierProvider<TaskNotifier, AsyncValue<List<Task>>>((ref) {
  return TaskNotifier();
});

/// Provider that holds the current search query and status filter.
final searchQueryProvider = StateProvider<String>((ref) => '');
final statusFilterProvider = StateProvider<TaskStatus?>((ref) => null);

/// Derived provider that filters tasks based on search query and status.
/// This allows the UI to reactively filter tasks without re-fetching from the API.
final filteredTasksProvider = Provider<List<Task>>((ref) {
  final tasksAsync = ref.watch(taskProvider);
  final searchQuery = ref.watch(searchQueryProvider);
  final statusFilter = ref.watch(statusFilterProvider);

  final tasks = tasksAsync.value ?? [];

  return tasks.where((task) {
    final matchesSearch = searchQuery.isEmpty ||
        task.title.toLowerCase().contains(searchQuery.toLowerCase()) ||
        task.description.toLowerCase().contains(searchQuery.toLowerCase());
    final matchesStatus = statusFilter == null || task.status == statusFilter;
    return matchesSearch && matchesStatus;
  }).toList();
});
