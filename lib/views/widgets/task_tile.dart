import 'package:flutter/material.dart';
import '../../models/task.dart';

class TaskTile extends StatelessWidget {
  final TaskModel task;
  final VoidCallback? onTap;
  const TaskTile({super.key, required this.task, this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(task.title),
      subtitle: Text(task.description),
      trailing: Icon(
        task.isCompleted ? Icons.check_circle : Icons.radio_button_unchecked,
      ),
      onTap: onTap,
    );
  }
}
