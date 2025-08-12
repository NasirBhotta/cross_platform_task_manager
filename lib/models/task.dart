import 'package:equatable/equatable.dart';
import 'attachment.dart';

// Extra: sample snippet for Task model (generate exactly)
class Task {
  final String id;
  final String title;
  final String description;
  final DateTime createdAt;
  final DateTime? dueDate;
  final bool isCompleted;
  final int priority;
  final List<String> labels;
  final List<Attachment> attachments;
  final DateTime? reminderAt;

  Task({
    required this.id,
    required this.title,
    required this.description,
    required this.createdAt,
    this.dueDate,
    this.isCompleted = false,
    this.priority = 2,
    this.labels = const [],
    this.attachments = const [],
    this.reminderAt,
  });
}

class TaskModel extends Equatable {
  final String id;
  final String title;
  final String description;
  final DateTime createdAt;
  final DateTime? dueDate;
  final bool isCompleted;
  final int priority;
  final List<String> labels;
  final List<Attachment> attachments;
  final DateTime? reminderAt;
  final DateTime? updatedAt;
  final bool isDeleted;

  const TaskModel({
    required this.id,
    required this.title,
    required this.description,
    required this.createdAt,
    this.dueDate,
    this.isCompleted = false,
    this.priority = 2,
    this.labels = const [],
    this.attachments = const [],
    this.reminderAt,
    this.updatedAt,
    this.isDeleted = false,
  });

  TaskModel copyWith({
    String? id,
    String? title,
    String? description,
    DateTime? createdAt,
    DateTime? dueDate,
    bool? isCompleted,
    int? priority,
    List<String>? labels,
    List<Attachment>? attachments,
    DateTime? reminderAt,
    DateTime? updatedAt,
    bool? isDeleted,
  }) {
    return TaskModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
      dueDate: dueDate ?? this.dueDate,
      isCompleted: isCompleted ?? this.isCompleted,
      priority: priority ?? this.priority,
      labels: labels ?? this.labels,
      attachments: attachments ?? this.attachments,
      reminderAt: reminderAt ?? this.reminderAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'createdAt': createdAt.toIso8601String(),
      'dueDate': dueDate?.toIso8601String(),
      'isCompleted': isCompleted,
      'priority': priority,
      'labels': labels,
      'attachments': attachments.map((a) => a.toMap()).toList(),
      'reminderAt': reminderAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'isDeleted': isDeleted,
    };
  }

  factory TaskModel.fromMap(Map<String, dynamic> map) {
    return TaskModel(
      id: map['id'] as String,
      title: map['title'] as String,
      description: map['description'] as String,
      createdAt: DateTime.parse(map['createdAt'] as String),
      dueDate: map['dueDate'] != null
          ? DateTime.parse(map['dueDate'] as String)
          : null,
      isCompleted: map['isCompleted'] as bool? ?? false,
      priority: map['priority'] as int? ?? 2,
      labels: (map['labels'] as List<dynamic>? ?? const [])
          .map((e) => e as String)
          .toList(),
      attachments: (map['attachments'] as List<dynamic>? ?? const [])
          .map((e) => Attachment.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList(),
      reminderAt: map['reminderAt'] != null
          ? DateTime.parse(map['reminderAt'] as String)
          : null,
      updatedAt: map['updatedAt'] != null
          ? DateTime.parse(map['updatedAt'] as String)
          : null,
      isDeleted: map['isDeleted'] as bool? ?? false,
    );
  }

  @override
  List<Object?> get props => [
    id,
    title,
    description,
    createdAt,
    dueDate,
    isCompleted,
    priority,
    labels,
    attachments,
    reminderAt,
    updatedAt,
    isDeleted,
  ];
}
