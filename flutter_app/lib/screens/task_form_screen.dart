import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../models/task.dart';
import '../models/task_status.dart';
import '../providers/task_provider.dart';
import '../providers/draft_provider.dart';

class TaskFormScreen extends ConsumerStatefulWidget {
  final String? taskId;

  const TaskFormScreen({super.key, this.taskId});

  @override
  ConsumerState<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends ConsumerState<TaskFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  bool _isSaving = false;
  bool _isEditMode = false;
  TaskStatus _selectedStatus = TaskStatus.todo;
  String? _selectedBlockedById;
  DateTime _selectedDueDate = DateTime.now().add(const Duration(days: 1));
  List<Task> _allTasks = [];

  @override
  void initState() {
    super.initState();
    _isEditMode = widget.taskId != null;

    if (_isEditMode) {
      _loadTaskForEdit();
    } else {
      _loadDraft();
    }
  }

  Future<void> _loadTaskForEdit() async {
    final tasks = ref.read(taskProvider).value ?? [];
    final task = tasks.firstWhere((t) => t.id == widget.taskId, orElse: () => throw Exception('Task not found'));

    setState(() {
      _titleController.text = task.title;
      _descriptionController.text = task.description;
      _selectedStatus = task.status;
      _selectedBlockedById = task.blockedById;
      _selectedDueDate = task.dueDate;
    });
  }

  Future<void> _loadDraft() async {
    await ref.read(draftProvider.notifier).loadDraft();
    final draftState = ref.read(draftProvider);
    if (mounted) {
      _titleController.text = draftState.title;
      _descriptionController.text = draftState.description;
    }
  }

  Future<void> _selectDueDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDueDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.dark(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              surface: AppColors.surface,
              onSurface: AppColors.text,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _selectedDueDate = picked);
      if (!_isEditMode) {
        ref.read(draftProvider.notifier).setDueDate(picked);
      }
    }
  }

  void _saveTask() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final task = Task(
        id: widget.taskId ?? '',
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        dueDate: _selectedDueDate,
        status: _selectedStatus,
        blockedById: _selectedBlockedById,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      if (_isEditMode) {
        await ref.read(taskProvider.notifier).updateTask(widget.taskId!, task);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Task updated successfully'),
              backgroundColor: AppColors.success,
            ),
          );
        }
      } else {
        await ref.read(taskProvider.notifier).createTask(task);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Task created successfully'),
              backgroundColor: AppColors.success,
            ),
          );
        }
        await ref.read(draftProvider.notifier).clearDraft();
      }

      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save task: ${e.toString()}'),
            backgroundColor: Colors.redAccent,
            action: SnackBarAction(
              label: 'Retry',
              textColor: Colors.white,
              onPressed: _saveTask,
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  void _close() async {
    if (!_isEditMode && (_titleController.text.isNotEmpty || _descriptionController.text.isNotEmpty)) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text('Discard draft?', style: TextStyle(color: AppColors.text)),
          content: const Text('Your unsaved changes will be lost', style: TextStyle(color: AppColors.textSecondary)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Keep editing', style: TextStyle(color: AppColors.textSecondary)),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Discard'),
            ),
          ],
        ),
      );
      if (confirmed == true) {
        await ref.read(draftProvider.notifier).clearDraft();
        if (mounted) Navigator.pop(context);
      }
    } else {
      if (!_isEditMode) {
        await ref.read(draftProvider.notifier).clearDraft();
      }
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final allTasksState = ref.watch(taskProvider);
    _allTasks = allTasksState.value ?? [];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        leading: IconButton(
          icon: const Text('×', style: TextStyle(fontSize: 28, color: AppColors.text)),
          onPressed: _isSaving ? null : _close,
        ),
        title: Text(_isEditMode ? 'Edit task' : 'New task'),
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton.icon(
              onPressed: _isSaving ? null : _saveTask,
              icon: _isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Icon(Icons.check, size: 18),
              label: Text(_isSaving ? '' : 'Save'),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Title field
            TextFormField(
              controller: _titleController,
              enabled: !_isSaving,
              decoration: const InputDecoration(
                labelText: 'Title *',
                hintText: 'Enter task title',
                prefixIcon: Icon(Icons.title, color: AppColors.textSecondary),
              ),
              maxLength: 100,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (value) {
                if (!_isEditMode) {
                  ref.read(draftProvider.notifier).setTitle(value, saveDraft: true);
                }
              },
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Title is required';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            // Description field
            TextFormField(
              controller: _descriptionController,
              enabled: !_isSaving,
              decoration: const InputDecoration(
                labelText: 'Description',
                hintText: 'Enter task description (optional)',
                prefixIcon: Icon(Icons.description, color: AppColors.textSecondary),
                alignLabelWithHint: true,
              ),
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (value) {
                if (!_isEditMode) {
                  ref.read(draftProvider.notifier).setDescription(value, saveDraft: true);
                }
              },
            ),
            const SizedBox(height: 24),
            // Due Date field
            InkWell(
              onTap: _isSaving ? null : _selectDueDate,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today, color: AppColors.textSecondary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Due Date',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${_selectedDueDate.day}/${_selectedDueDate.month}/${_selectedDueDate.year}',
                            style: const TextStyle(
                              fontSize: 16,
                              color: AppColors.text,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios, size: 14, color: AppColors.textSecondary),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Status dropdown
            DropdownButtonFormField<TaskStatus>(
              initialValue: _selectedStatus,
              decoration: const InputDecoration(
                labelText: 'Status',
                prefixIcon: Icon(Icons.flag, color: AppColors.textSecondary),
              ),
              items: [
                DropdownMenuItem(
                  value: TaskStatus.todo,
                  child: Row(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: AppColors.muted,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text('To Do'),
                    ],
                  ),
                ),
                DropdownMenuItem(
                  value: TaskStatus.in_progress,
                  child: Row(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: AppColors.warning,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text('In Progress'),
                    ],
                  ),
                ),
                DropdownMenuItem(
                  value: TaskStatus.done,
                  child: Row(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: AppColors.success,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text('Done'),
                    ],
                  ),
                ),
              ],
              onChanged: _isSaving ? null : (value) {
                if (value != null) {
                  setState(() => _selectedStatus = value);
                  if (!_isEditMode) {
                    ref.read(draftProvider.notifier).setStatus(value);
                  }
                }
              },
            ),
            const SizedBox(height: 16),
            // Blocked By dropdown
            DropdownButtonFormField<String?>(
              initialValue: _selectedBlockedById,
              decoration: const InputDecoration(
                labelText: 'Blocked By',
                hintText: 'Select a task that blocks this one (optional)',
                prefixIcon: Icon(Icons.lock_outline, color: AppColors.textSecondary),
              ),
              items: [
                const DropdownMenuItem(
                  value: null,
                  child: Text('None'),
                ),
                ..._allTasks
                    .where((t) => t.id != widget.taskId)
                    .map((task) => DropdownMenuItem(
                          value: task.id,
                          child: Text(
                            task.title,
                            overflow: TextOverflow.ellipsis,
                          ),
                        )),
              ],
              onChanged: _isSaving ? null : (value) {
                setState(() => _selectedBlockedById = value);
                if (!_isEditMode) {
                  ref.read(draftProvider.notifier).setBlockedById(value);
                }
              },
              isExpanded: true,
            ),
            const SizedBox(height: 32),
            // Save button (also shown at bottom for convenience)
            SizedBox(
              width: double.infinity,
              height: 56,
              child: FilledButton(
                onPressed: _isSaving ? null : _saveTask,
                child: _isSaving
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Text('Save Task', style: TextStyle(fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }
}
