import 'package:flutter/material.dart';
import '../models/task.dart';
import '../models/task_status.dart';

class StatusBadge extends StatelessWidget {
  final TaskStatus status;

  const StatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      TaskStatus.todo => Colors.grey,
      TaskStatus.in_progress => Colors.blue,
      TaskStatus.done => Colors.green,
    };

    final label = switch (status) {
      TaskStatus.todo => 'To Do',
      TaskStatus.in_progress => 'In Progress',
      TaskStatus.done => 'Done',
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
