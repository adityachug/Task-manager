import 'package:flutter/material.dart';
import '../models/task_status.dart';
import '../core/theme.dart';

class StatusBadge extends StatelessWidget {
  final TaskStatus status;
  final bool small;

  const StatusBadge({super.key, required this.status, this.small = false});

  @override
  Widget build(BuildContext context) {
    final (color, label) = switch (status) {
      TaskStatus.todo => (AppColors.muted, 'To Do'),
      TaskStatus.in_progress => (AppColors.warning, 'In Progress'),
      TaskStatus.done => (AppColors.success, 'Done'),
    };

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: small ? 6 : 8,
        vertical: small ? 2 : 4,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: small ? 10 : 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
