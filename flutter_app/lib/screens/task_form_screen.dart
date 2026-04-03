import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class TaskFormScreen extends ConsumerWidget {
  final String? taskId;

  const TaskFormScreen({super.key, this.taskId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: Text(taskId == null ? 'New Task' : 'Edit Task'),
      ),
      body: const Center(
        child: Text('Task form - coming soon'),
      ),
    );
  }
}
