import 'package:flutter/material.dart';
import '../models/task.dart';
import '../models/task_status.dart';
import 'status_badge.dart';
import '../core/theme.dart';

class TaskCard extends StatelessWidget {
  final Task task;
  final bool isBlocked;
  final String? blockerTitle;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const TaskCard({
    super.key,
    required this.task,
    this.isBlocked = false,
    this.blockerTitle,
    this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final isBlockedState = isBlocked && task.status != TaskStatus.done;

    return Opacity(
      opacity: isBlockedState ? 0.45 : 1.0,
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Blocked banner
                if (isBlockedState && blockerTitle != null)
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
                      child: Text(
                        task.title,
                        style: const TextStyle(
                          color: AppColors.text,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusBadge(status: task.status, small: true),
                  ],
                ),
                const SizedBox(height: 6),
                // Description (2 lines max)
                if (task.description.isNotEmpty)
                  Text(
                    task.description,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                const SizedBox(height: 10),
                // Due date
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today_outlined,
                      size: 12,
                      color: _getDueDateColor(),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _formatDueDate(),
                      style: TextStyle(
                        color: _getDueDateColor(),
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

  String _formatDueDate() {
    final now = DateTime.now();
    final dueDate = task.dueDate;
    final isOverdue = dueDate.isBefore(now) && task.status != TaskStatus.done;

    final formatted = '${dueDate.day}/${dueDate.month}/${dueDate.year}';
    return isOverdue ? 'Overdue: $formatted' : 'Due: $formatted';
  }

  Color _getDueDateColor() {
    if (task.status == TaskStatus.done) return AppColors.success;
    final isOverdue = task.dueDate.isBefore(DateTime.now());
    return isOverdue ? Colors.redAccent : AppColors.textSecondary;
  }
}
