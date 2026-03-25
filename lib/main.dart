import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flodo AI Task Manager',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: const TaskListPage(),
    );
  }
}

class Task {
  final int id;
  final String title;
  final String description;
  final DateTime dueDate;
  final String status;
  final int? blockedById;

  Task({
    required this.id,
    required this.title,
    required this.description,
    required this.dueDate,
    required this.status,
    this.blockedById,
  });

  Task copyWith({
    int? id,
    String? title,
    String? description,
    DateTime? dueDate,
    String? status,
    int? blockedById,
  }) {
    return Task(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      dueDate: dueDate ?? this.dueDate,
      status: status ?? this.status,
      blockedById: blockedById ?? this.blockedById,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'dueDate': dueDate.toIso8601String(),
      'status': status,
      'blockedById': blockedById,
    };
  }

  factory Task.fromJson(Map<String, dynamic> json) {
    return Task(
      id: json['id'] as int,
      title: json['title'] as String,
      description: json['description'] as String,
      dueDate: DateTime.parse(json['dueDate'] as String),
      status: json['status'] as String,
      blockedById: json['blockedById'] != null ? json['blockedById'] as int : null,
    );
  }
}

class TaskConstants {
  static const statuses = ['To-Do', 'In Progress', 'Done'];
  static const all = 'All';
}

class TaskListPage extends StatefulWidget {
  const TaskListPage({super.key});

  @override
  State<TaskListPage> createState() => _TaskListPageState();
}

class _TaskListPageState extends State<TaskListPage> {
  final List<Task> _tasks = [];
  String _search = '';
  String _statusFilter = TaskConstants.all;

  @override
  void initState() {
    super.initState();
    _loadTasks();
  }

  Future<void> _loadTasks() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('tasks');
    if (raw != null) {
      final loaded = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
      setState(() {
        _tasks
          ..clear()
          ..addAll(loaded.map((e) => Task.fromJson(e)));
      });
    }
  }

  Future<void> _saveTasks() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_tasks.map((t) => t.toJson()).toList());
    await prefs.setString('tasks', encoded);
  }

  Future<void> _clearDraft() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('task_draft');
  }

  List<Task> get _filteredTasks {
    final query = _search.toLowerCase().trim();
    return _tasks.where((task) {
      final titleMatch = task.title.toLowerCase().contains(query);
      final statusMatch = _statusFilter == TaskConstants.all || task.status == _statusFilter;
      return titleMatch && statusMatch;
    }).toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
  }

  Task? _findById(int id) {
    try {
      return _tasks.firstWhere((t) => t.id == id);
    } catch (_) {
      return null;
    }
  }

  bool _isBlocked(Task task) {
    if (task.blockedById == null) return false;
    final blocker = _findById(task.blockedById!);
    if (blocker == null) return false;
    return blocker.status != 'Done';
  }

  Future<void> _confirmDelete(Task task) async {
    final should = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Task'),
        content: Text('Delete "${task.title}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (should == true) {
      setState(() => _tasks.removeWhere((t) => t.id == task.id));
      await _saveTasks();
    }
  }

  Future<void> _openTaskForm({Task? task}) async {
    final result = await Navigator.push<Task>(
      context,
      MaterialPageRoute(
        builder: (context) => TaskFormPage(
          task: task,
          allTasks: _tasks,
        ),
      ),
    );

    if (result != null) {
      if (task == null) {
        setState(() {
          _tasks.add(result);
        });
      } else {
        final idx = _tasks.indexWhere((t) => t.id == result.id);
        if (idx >= 0) {
          setState(() {
            _tasks[idx] = result;
          });
        }
      }
      await _saveTasks();
      if (task == null) {
        await _clearDraft();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tasks = _filteredTasks;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Flodo AI Task Manager'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            TextField(
              decoration: const InputDecoration(
                labelText: 'Search by title',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (value) => setState(() => _search = value),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Text('Status filter:'),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _statusFilter,
                    items: [TaskConstants.all, ...TaskConstants.statuses]
                        .map((status) => DropdownMenuItem(value: status, child: Text(status)))
                        .toList(),
                    onChanged: (value) {
                      if (value != null) setState(() => _statusFilter = value);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: tasks.isEmpty
                  ? const Center(child: Text('No tasks yet. Tap + to add.'))
                  : ListView.builder(
                      itemCount: tasks.length,
                      itemBuilder: (context, index) {
                        final task = tasks[index];
                        final blocked = _isBlocked(task);
                        final blocker = task.blockedById != null ? _findById(task.blockedById!) : null;

                        return Card(
                          elevation: 1,
                          color: blocked ? Colors.grey.shade200 : Colors.white,
                          child: ListTile(
                            title: Text(
                              task.title,
                              style: TextStyle(
                                decoration: task.status == 'Done' ? TextDecoration.lineThrough : null,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(task.description),
                                const SizedBox(height: 3),
                                Text('Due: ${task.dueDate.toLocal().toString().split(' ')[0]}'),
                                Text('Status: ${task.status}'),
                                if (blocker != null)
                                  Text('Blocked by: ${blocker.title} (${blocker.status})'),
                                if (blocked)
                                  const Text('Blocked until dependency is Done', style: TextStyle(color: Colors.red))
                              ],
                            ),
                            isThreeLine: true,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit),
                                  onPressed: () => _openTaskForm(task: task),
                                  tooltip: 'Edit',
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete),
                                  onPressed: () => _confirmDelete(task),
                                  tooltip: 'Delete',
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openTaskForm(),
        child: const Icon(Icons.add),
        tooltip: 'Add task',
      ),
    );
  }
}

class TaskFormPage extends StatefulWidget {
  final Task? task;
  final List<Task> allTasks;

  const TaskFormPage({super.key, this.task, required this.allTasks});

  @override
  State<TaskFormPage> createState() => _TaskFormPageState();
}

class _TaskFormPageState extends State<TaskFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  DateTime? _dueDate;
  String _status = TaskConstants.statuses.first;
  int? _blockedById;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    if (widget.task != null) {
      _loadFromTask(widget.task!);
    } else {
      _loadDraft();
    }
    _titleController.addListener(_saveDraft);
    _descController.addListener(_saveDraft);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  void _loadFromTask(Task task) {
    _titleController.text = task.title;
    _descController.text = task.description;
    _dueDate = task.dueDate;
    _status = task.status;
    _blockedById = task.blockedById;
  }

  Future<void> _loadDraft() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('task_draft');
    if (raw == null) return;
    final data = jsonDecode(raw) as Map<String, dynamic>;

    setState(() {
      _titleController.text = data['title'] as String? ?? '';
      _descController.text = data['description'] as String? ?? '';
      _status = data['status'] as String? ?? TaskConstants.statuses.first;
      _blockedById = data['blockedById'] as int?;
      if (data['dueDate'] != null) {
        _dueDate = DateTime.tryParse(data['dueDate'] as String);
      }
    });
  }

  Future<void> _saveDraft() async {
    if (widget.task != null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'task_draft',
      jsonEncode({
        'title': _titleController.text,
        'description': _descController.text,
        'dueDate': _dueDate?.toIso8601String(),
        'status': _status,
        'blockedById': _blockedById,
      }),
    );
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? now,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (selected != null) {
      setState(() {
        _dueDate = selected;
      });
      await _saveDraft();
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _dueDate == null) return;

    setState(() => _isSaving = true);
    await Future.delayed(const Duration(seconds: 2));

    final id = widget.task?.id ?? DateTime.now().millisecondsSinceEpoch;
    final newTask = Task(
      id: id,
      title: _titleController.text.trim(),
      description: _descController.text.trim(),
      dueDate: _dueDate!,
      status: _status,
      blockedById: _blockedById,
    );

    if (widget.task == null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('task_draft');
    }

    if (!mounted) return;
    setState(() => _isSaving = false);
    Navigator.of(context).pop(newTask);
  }

  @override
  Widget build(BuildContext context) {
    final availableBlockedTasks = widget.allTasks
        .where((t) => t.id != widget.task?.id)
        .toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.task == null ? 'Create Task' : 'Edit Task'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Title'),
                validator: (value) => value == null || value.trim().isEmpty ? 'Title is required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descController,
                decoration: const InputDecoration(labelText: 'Description'),
                maxLines: 4,
                validator: (value) => value == null || value.trim().isEmpty ? 'Description is required' : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Text('Due date: '),
                  Text(_dueDate == null ? 'Not set' : _dueDate!.toLocal().toString().split(' ')[0]),
                  const SizedBox(width: 8),
                  FilledButton(onPressed: _pickDueDate, child: const Text('Pick date')),
                ],
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _status,
                items: TaskConstants.statuses.map((status) => DropdownMenuItem(value: status, child: Text(status))).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _status = value);
                    _saveDraft();
                  }
                },
                decoration: const InputDecoration(labelText: 'Status'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int?>(
                initialValue: _blockedById,
                items: [
                  const DropdownMenuItem(value: null, child: Text('No blocker')),
                  ...availableBlockedTasks.map(
                    (t) => DropdownMenuItem(value: t.id, child: Text('${t.title} (${t.status})')),
                  )
                ],
                onChanged: (value) {
                  setState(() => _blockedById = value);
                  _saveDraft();
                },
                decoration: const InputDecoration(labelText: 'Blocked by (optional)'),
              ),
              const SizedBox(height: 24),
              _isSaving
                  ? const CircularProgressIndicator()
                  : FilledButton.icon(
                      onPressed: _save,
                      icon: const Icon(Icons.save),
                      label: Text(widget.task == null ? 'Create task' : 'Update task'),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
