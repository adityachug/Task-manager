import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart';
import 'package:lottie/lottie.dart';
import '../core/theme.dart';
import '../models/task.dart';
import '../models/task_status.dart';
import '../providers/task_provider.dart';
import '../providers/draft_provider.dart';
import '../widgets/status_badge.dart';
import 'task_form_screen.dart';

const Color _matchHighlight = Color(0xFF6C63FF);

class TaskListScreen extends ConsumerStatefulWidget {
  const TaskListScreen({super.key});

  @override
  ConsumerState<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends ConsumerState<TaskListScreen> {
  String _searchQuery = '';
  TaskStatus? _filterStatus;
  Timer? _debounceTimer;
  bool _hasShownError = false;
  late TextEditingController _searchController;
  late FocusNode _searchFocusNode;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _searchFocusNode = FocusNode();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshTasks());
  }

  void _showErrorSnackBar(String message) {
    if (!_hasShownError) {
      _hasShownError = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: Colors.redAccent,
            action: SnackBarAction(
              label: 'Retry',
              textColor: Colors.white,
              onPressed: () {
                _hasShownError = false;
                _refreshTasks();
              },
            ),
          ),
        );
      });
    }
  }

  void _onSearchChanged(String query) {
    if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      setState(() => _searchQuery = query);
      ref.read(searchQueryProvider.notifier).state = query;
      _refreshTasks();
    });
  }

  void _refreshTasks() {
    ref.read(taskProvider.notifier).loadTasks(
      search: _searchQuery.isEmpty ? null : _searchQuery,
      status: _filterStatus,
    );
  }

  List<Task> _getSuggestions(String query) {
    if (query.isEmpty) return [];
    final allTasks = ref.read(taskProvider).value ?? [];
    final matches = allTasks
        .where((task) => task.title.toLowerCase().contains(query.toLowerCase()))
        .take(5)
        .toList();
    return matches;
  }

  void _openCreateTask() {
    ref.read(draftProvider.notifier).reset();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const TaskFormScreen()),
    );
  }

  Widget _buildSuggestion(Task task, String query) {
    final title = task.title;
    final lowerTitle = title.toLowerCase();
    final lowerQuery = query.toLowerCase();
    final startIndex = lowerTitle.indexOf(lowerQuery);

    if (startIndex == -1) {
      return Text(title, style: const TextStyle(color: AppColors.text));
    }

    return RichText(
      text: TextSpan(
        style: const TextStyle(color: AppColors.text),
        children: [
          TextSpan(text: title.substring(0, startIndex)),
          TextSpan(
            text: title.substring(startIndex, startIndex + query.length),
            style: const TextStyle(
              color: _matchHighlight,
              fontWeight: FontWeight.bold,
            ),
          ),
          TextSpan(text: title.substring(startIndex + query.length)),
        ],
      ),
    );
  }

  void _showDeleteDialog(Task task) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Delete Task?', style: TextStyle(color: AppColors.text)),
        content: Text(
          'Are you sure you want to delete "${task.title}"?',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
          ),
          FilledButton(
            onPressed: () {
              ref.read(taskProvider.notifier).deleteTask(task.id);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Task deleted'),
                  backgroundColor: AppColors.success,
                ),
              );
            },
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _openEditTask(Task task) {
    ref.read(draftProvider.notifier).setFromTask(task);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => TaskFormScreen(taskId: task.id)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tasksState = ref.watch(taskProvider);
    final allTasks = tasksState.value ?? [];
    final filteredTasks = ref.watch(filteredTasksProvider);

    // Build blocked map
    Map<String, Task?> blockerMap = {};
    for (final task in filteredTasks) {
      if (task.blockedById != null) {
        blockerMap[task.id] = allTasks.firstWhere(
          (t) => t.id == task.blockedById,
          orElse: () => task,
        );
      }
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Flodo Tasks'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshTasks,
          ),
        ],
      ),
      body: Column(
        children: [
          // Search bar with autocomplete
          Padding(
            padding: const EdgeInsets.all(16),
            child: Autocomplete<Task>(
              optionsBuilder: (textEditingValue) {
                if (textEditingValue.text.isEmpty) return const Iterable<Task>.empty();
                return _getSuggestions(textEditingValue.text);
              },
              displayStringForOption: (task) => task.title,
              fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
                return TextField(
                  controller: controller,
                  focusNode: focusNode,
                  onChanged: _onSearchChanged,
                  decoration: InputDecoration(
                    hintText: 'Search tasks...',
                    prefixIcon: const Icon(Icons.search, color: AppColors.textSecondary),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, color: AppColors.textSecondary),
                            onPressed: () {
                              controller.clear();
                              setState(() => _searchQuery = '');
                              ref.read(searchQueryProvider.notifier).state = '';
                              _refreshTasks();
                            },
                          )
                        : null,
                  ),
                );
              },
              optionsViewOpenDirection: OptionsViewOpenDirection.down,
              optionsViewBuilder: (context, onSelected, options) {
                final query = _searchController.text;
                return Align(
                  alignment: Alignment.topLeft,
                  child: Material(
                    elevation: 8,
                    borderRadius: BorderRadius.circular(12),
                    color: AppColors.surface,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 250),
                      child: ListView.builder(
                        padding: EdgeInsets.zero,
                        shrinkWrap: true,
                        itemCount: options.length,
                        itemBuilder: (context, index) {
                          final task = options.elementAt(index);
                          return ListTile(
                            title: _buildSuggestion(task, query),
                            onTap: () {
                              onSelected(task);
                            },
                          );
                        },
                      ),
                    ),
                  ),
                );
              },
              onSelected: (task) {
                setState(() {
                  _searchQuery = task.title;
                });
                ref.read(searchQueryProvider.notifier).state = task.title;
                _refreshTasks();
              },
            ),
          ),
          // Status filter chips
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                FilterChip(
                  label: const Text('All'),
                  selected: _filterStatus == null,
                  onSelected: (selected) {
                    setState(() => _filterStatus = null);
                    ref.read(statusFilterProvider.notifier).state = null;
                    _refreshTasks();
                  },
                  backgroundColor: AppColors.surface,
                  selectedColor: AppColors.primary.withOpacity(0.3),
                  checkmarkColor: AppColors.primary,
                  labelStyle: TextStyle(
                    color: _filterStatus == null ? AppColors.text : AppColors.textSecondary,
                    fontWeight: _filterStatus == null ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('To Do'),
                  selected: _filterStatus == TaskStatus.todo,
                  onSelected: (selected) {
                    setState(() => _filterStatus = TaskStatus.todo);
                    ref.read(statusFilterProvider.notifier).state = TaskStatus.todo;
                    _refreshTasks();
                  },
                  backgroundColor: AppColors.surface,
                  selectedColor: AppColors.muted.withOpacity(0.3),
                  checkmarkColor: AppColors.muted,
                  labelStyle: TextStyle(
                    color: _filterStatus == TaskStatus.todo ? AppColors.text : AppColors.textSecondary,
                    fontWeight: _filterStatus == TaskStatus.todo ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('In Progress'),
                  selected: _filterStatus == TaskStatus.in_progress,
                  onSelected: (selected) {
                    setState(() => _filterStatus = TaskStatus.in_progress);
                    ref.read(statusFilterProvider.notifier).state = TaskStatus.in_progress;
                    _refreshTasks();
                  },
                  backgroundColor: AppColors.surface,
                  selectedColor: AppColors.warning.withOpacity(0.3),
                  checkmarkColor: AppColors.warning,
                  labelStyle: TextStyle(
                    color: _filterStatus == TaskStatus.in_progress ? AppColors.text : AppColors.textSecondary,
                    fontWeight: _filterStatus == TaskStatus.in_progress ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('Done'),
                  selected: _filterStatus == TaskStatus.done,
                  onSelected: (selected) {
                    setState(() => _filterStatus = TaskStatus.done);
                    ref.read(statusFilterProvider.notifier).state = TaskStatus.done;
                    _refreshTasks();
                  },
                  backgroundColor: AppColors.surface,
                  selectedColor: AppColors.success.withOpacity(0.3),
                  checkmarkColor: AppColors.success,
                  labelStyle: TextStyle(
                    color: _filterStatus == TaskStatus.done ? AppColors.text : AppColors.textSecondary,
                    fontWeight: _filterStatus == TaskStatus.done ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Task list
          Expanded(
            child: tasksState.when(
              data: (_) {
                _hasShownError = false;
                if (filteredTasks.isEmpty) {
                  return _buildEmptyState();
                }
                return RefreshIndicator(
                  onRefresh: () async => _refreshTasks(),
                  color: AppColors.primary,
                  child: ListView.builder(
                    padding: const EdgeInsets.only(bottom: 80),
                    itemCount: filteredTasks.length,
                    itemBuilder: (context, index) {
                      final task = filteredTasks[index];
                      final blocker = blockerMap[task.id];
                      final isBlocked = blocker != null && blocker.status != TaskStatus.done;
                      return _buildTaskTile(task, isBlocked, blocker?.title);
                    },
                  ),
                );
              },
              loading: () => _buildShimmerList(),
              error: (error, stack) {
                _showErrorSnackBar('Failed to load tasks: ${error.toString()}');
                return _buildShimmerList();
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreateTask,
        icon: const Icon(Icons.add),
        label: const Text('New Task'),
      ),
    );
  }

  Widget _buildTaskTile(Task task, bool isBlocked, String? blockerTitle) {
    // Highlight matching text in title and description
    final highlightedTitle = _highlightText(task.title, _searchQuery);
    final highlightedDescription = _highlightText(task.description, _searchQuery);

    return GestureDetector(
      onTap: () => _openEditTask(task),
      onLongPress: () => _showDeleteDialog(task),
      child: Opacity(
        opacity: isBlocked ? 0.45 : 1.0,
        child: Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Blocked banner
                if (isBlocked && blockerTitle != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: AppColors.blocked.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.blocked.withOpacity(0.5)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.lock_outline, size: 14, color: AppColors.blocked),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Blocked by: $blockerTitle',
                            style: const TextStyle(
                              color: AppColors.blocked,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                // Title and status row
                Row(
                  children: [
                    Expanded(
                      child: RichText(
                        text: highlightedTitle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusBadge(status: task.status, small: true),
                  ],
                ),
                const SizedBox(height: 6),
                // Description (2 lines max) with highlighting
                if (task.description.isNotEmpty)
                  SizedBox(
                    child: RichText(
                      text: TextSpan(
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                        children: highlightedDescription is TextSpan
                            ? [highlightedDescription]
                            : [TextSpan(text: task.description)],
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                const SizedBox(height: 10),
                // Due date
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today_outlined,
                      size: 12,
                      color: _getDueDateColor(task),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _formatDueDate(task),
                      style: TextStyle(
                        color: _getDueDateColor(task),
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InlineSpan _highlightText(String text, String query) {
    if (query.isEmpty) {
      return TextSpan(
        text: text,
        style: const TextStyle(color: AppColors.text),
      );
    }
    final lowerText = text.toLowerCase();
    final lowerQuery = query.toLowerCase();
    final index = lowerText.indexOf(lowerQuery);
    if (index == -1) {
      return TextSpan(
        text: text,
        style: const TextStyle(color: AppColors.text),
      );
    }
    return TextSpan(
      style: const TextStyle(color: AppColors.text),
      children: [
        TextSpan(text: text.substring(0, index)),
        TextSpan(
          text: text.substring(index, index + query.length),
          style: const TextStyle(
            backgroundColor: AppColors.primary,
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        TextSpan(text: text.substring(index + query.length)),
      ],
    );
  }

  Color _getDueDateColor(Task task) {
    if (task.status == TaskStatus.done) return AppColors.success;
    final isOverdue = task.dueDate.isBefore(DateTime.now());
    return isOverdue ? Colors.redAccent : AppColors.textSecondary;
  }

  String _formatDueDate(Task task) {
    final now = DateTime.now();
    final dueDate = task.dueDate;
    final isOverdue = dueDate.isBefore(now) && task.status != TaskStatus.done;
    final formatted = '${dueDate.day}/${dueDate.month}/${dueDate.year}';
    return isOverdue ? 'Overdue: $formatted' : 'Due: $formatted';
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 200,
            height: 200,
            child: Lottie.asset(
              'assets/animations/empty_state.json',
              repeat: true,
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _searchQuery.isNotEmpty || _filterStatus != null
                ? 'No matching tasks'
                : 'No tasks yet',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _searchQuery.isNotEmpty || _filterStatus != null
                ? 'Try adjusting your filters'
                : 'Tap + to create your first task',
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShimmerList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 5,
      itemBuilder: (context, index) {
        return Shimmer.fromColors(
          baseColor: AppColors.surface,
          highlightColor: AppColors.blocked,
          child: Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 120,
                        height: 16,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        width: 60,
                        height: 20,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    height: 14,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: 100,
                    height: 12,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }
}
