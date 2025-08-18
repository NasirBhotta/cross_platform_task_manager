import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../blocs/tasks/task_bloc.dart';
import '../../blocs/tasks/task_event.dart';
import '../../blocs/tasks/task_state.dart';
import '../../models/task.dart';

class AddEditTaskPage extends StatefulWidget {
  const AddEditTaskPage({super.key});

  @override
  State<AddEditTaskPage> createState() => _AddEditTaskPageState();
}

class _AddEditTaskPageState extends State<AddEditTaskPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  TaskModel? _editingTask;
  DateTime? _selectedDueDate;
  DateTime? _selectedReminderDate;
  int _selectedPriority =
      0; // 0 = Normal, 1 = Low, 2 = Medium, 3 = High, 4 = Urgent
  List<String> _labels = [];
  final _labelController = TextEditingController();

  bool _isEditing = false;
  bool _isInitialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (!_isInitialized) {
      final route = ModalRoute.of(context);
      final arguments = route?.settings.arguments;

      print('=== AddEditTaskPage DEBUG ===');
      print('Route name: ${route?.settings.name}');
      print('Arguments: $arguments');
      print('Arguments type: ${arguments.runtimeType}');
      print('Is arguments null: ${arguments == null}');

      if (arguments is TaskModel) {
        _editingTask = arguments;
        _isEditing = true;
        print('SUCCESS: Found TaskModel argument');
        print('Task ID: ${_editingTask?.id}');
        print('Task Title: ${_editingTask?.title}');
        print('Task Description: ${_editingTask?.description}');
        _loadTaskData();
      } else {
        _isEditing = false;
        print('No TaskModel found - creating new task');
        if (arguments != null) {
          print('Arguments content: $arguments');
        }
      }

      _isInitialized = true;
      print('=== END DEBUG ===');
    }
  }

  void _loadTaskData() {
    if (_editingTask == null) return;

    print('AddEditTaskPage - Loading task data for editing');

    // Pre-populate form fields
    _titleController.text = _editingTask!.title;
    _descriptionController.text = _editingTask!.description;
    _selectedDueDate = _editingTask!.dueDate;
    _selectedReminderDate = _editingTask!.reminderAt;
    _selectedPriority = _editingTask!.priority;
    _labels = List<String>.from(_editingTask!.labels);

    print('AddEditTaskPage - Loaded data:');
    print('  Title: ${_titleController.text}');
    print('  Description: ${_descriptionController.text}');
    print('  Due date: $_selectedDueDate');
    print('  Priority: $_selectedPriority');
    print('  Labels: $_labels');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _labelController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Task' : 'Add Task'),
        actions: [
          TextButton(
            onPressed: _saveTask,
            child: const Text('Save', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: BlocListener<TaskBloc, TaskState>(
        listener: (context, state) {
          if (state is TaskFailure) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(state.message)));
          } else if (state is TaskLoaded) {
            // Task saved successfully, go back
            Navigator.of(context).pop();
          }
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title field
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: 'Title *',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter a title';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Description field
                TextFormField(
                  controller: _descriptionController,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                ),
                const SizedBox(height: 16),

                // Due Date
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.calendar_today),
                    title: const Text('Due Date'),
                    subtitle: Text(
                      _selectedDueDate != null
                          ? _formatDate(_selectedDueDate!)
                          : 'Not set',
                    ),
                    trailing:
                        _selectedDueDate != null
                            ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed:
                                  () => setState(() => _selectedDueDate = null),
                            )
                            : null,
                    onTap: _selectDueDate,
                  ),
                ),
                const SizedBox(height: 16),

                // Reminder
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.notification_important),
                    title: const Text('Reminder'),
                    subtitle: Text(
                      _selectedReminderDate != null
                          ? _formatDate(_selectedReminderDate!)
                          : 'Not set',
                    ),
                    trailing:
                        _selectedReminderDate != null
                            ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed:
                                  () => setState(
                                    () => _selectedReminderDate = null,
                                  ),
                            )
                            : null,
                    onTap: _selectReminderDate,
                  ),
                ),
                const SizedBox(height: 16),

                // Priority
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Priority',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<int>(
                          value: _selectedPriority,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(value: 0, child: Text('Normal')),
                            DropdownMenuItem(value: 1, child: Text('Low')),
                            DropdownMenuItem(value: 2, child: Text('Medium')),
                            DropdownMenuItem(value: 3, child: Text('High')),
                            DropdownMenuItem(value: 4, child: Text('Urgent')),
                          ],
                          onChanged:
                              (value) => setState(
                                () => _selectedPriority = value ?? 0,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Labels
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Labels',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _labelController,
                                decoration: const InputDecoration(
                                  hintText: 'Add label',
                                  border: OutlineInputBorder(),
                                ),
                                onFieldSubmitted: _addLabel,
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              icon: const Icon(Icons.add),
                              onPressed: () => _addLabel(_labelController.text),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (_labels.isNotEmpty)
                          Wrap(
                            spacing: 8,
                            children:
                                _labels
                                    .map(
                                      (label) => Chip(
                                        label: Text(label),
                                        onDeleted: () => _removeLabel(label),
                                      ),
                                    )
                                    .toList(),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 32),

                // Save Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _saveTask,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: Text(_isEditing ? 'Update Task' : 'Create Task'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _selectDueDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDueDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (picked != null) {
      final TimeOfDay? time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(_selectedDueDate ?? DateTime.now()),
      );

      if (time != null) {
        setState(() {
          _selectedDueDate = DateTime(
            picked.year,
            picked.month,
            picked.day,
            time.hour,
            time.minute,
          );
        });
      }
    }
  }

  Future<void> _selectReminderDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedReminderDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (picked != null) {
      final TimeOfDay? time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(
          _selectedReminderDate ?? DateTime.now(),
        ),
      );

      if (time != null) {
        setState(() {
          _selectedReminderDate = DateTime(
            picked.year,
            picked.month,
            picked.day,
            time.hour,
            time.minute,
          );
        });
      }
    }
  }

  void _addLabel(String label) {
    if (label.trim().isNotEmpty && !_labels.contains(label.trim())) {
      setState(() {
        _labels.add(label.trim());
        _labelController.clear();
      });
    }
  }

  void _removeLabel(String label) {
    setState(() {
      _labels.remove(label);
    });
  }

  void _saveTask() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    print('AddEditTaskPage - Saving task');
    print('  Is editing: $_isEditing');
    print('  Title: ${_titleController.text}');

    if (_isEditing && _editingTask != null) {
      // Update existing task
      final updatedTask = TaskModel(
        id: _editingTask!.id,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        isCompleted: _editingTask!.isCompleted,
        priority: _selectedPriority,
        labels: _labels,
        dueDate: _selectedDueDate,
        reminderAt: _selectedReminderDate,
        createdAt: _editingTask!.createdAt,
        updatedAt: DateTime.now(),
      );

      print('AddEditTaskPage - Updating task: ${updatedTask.id}');
      context.read<TaskBloc>().add(UpdateTask(updatedTask));
    } else {
      // Create new task
      final newTask = TaskModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        isCompleted: false,
        priority: _selectedPriority,
        labels: _labels,
        dueDate: _selectedDueDate,
        reminderAt: _selectedReminderDate,
        createdAt: DateTime.now(),
        updatedAt: null,
      );

      print('AddEditTaskPage - Creating new task');
      context.read<TaskBloc>().add(AddTask(newTask));
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} at ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}
