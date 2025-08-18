import 'package:flutter/widgets.dart';

class TaskModel {
  final String id;
  final String title;
  final String description;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? dueDate;
  final DateTime? reminderAt;
  final bool isCompleted;
  final int priority;
  final List<String> labels;
  final bool isDeleted;

  const TaskModel({
    required this.id,
    required this.title,
    required this.description,
    required this.createdAt,
    this.updatedAt,
    this.dueDate,
    this.reminderAt,
    this.isCompleted = false,
    this.priority = 1,
    this.labels = const [],
    this.isDeleted = false,
  });

  TaskModel copyWith({
    String? id,
    String? title,
    String? description,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? dueDate,
    DateTime? reminderAt,
    bool? isCompleted,
    int? priority,
    List<String>? labels,
    bool? isDeleted,
  }) {
    return TaskModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      dueDate: dueDate ?? this.dueDate,
      reminderAt: reminderAt ?? this.reminderAt,
      isCompleted: isCompleted ?? this.isCompleted,
      priority: priority ?? this.priority,
      labels: labels ?? List.from(this.labels),
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'dueDate': dueDate?.toIso8601String(),
      'reminderAt': reminderAt?.toIso8601String(),
      'isCompleted': isCompleted,
      'priority': priority,
      'labels': labels,
      'isDeleted': isDeleted,
    };
  }

  factory TaskModel.fromMap(Map<String, dynamic> map) {
    try {
      return TaskModel(
        id: _getString(map, 'id'),
        title: _getString(map, 'title'),
        description: _getString(map, 'description'),
        createdAt: _getDateTime(map, 'createdAt') ?? DateTime.now(),
        updatedAt: _getDateTime(map, 'updatedAt'),
        dueDate: _getDateTime(map, 'dueDate'),
        reminderAt: _getDateTime(map, 'reminderAt'),
        isCompleted: _getBool(map, 'isCompleted'),
        priority: _getInt(map, 'priority', 1),
        labels: _getStringList(map, 'labels'),
        isDeleted: _getBool(map, 'isDeleted'),
      );
    } catch (e) {
      throw FormatException('Error parsing TaskModel from map: $e');
    }
  }

  // Helper methods for safe type conversion
  static String _getString(
    Map<String, dynamic> map,
    String key, [
    String defaultValue = '',
  ]) {
    final value = map[key];
    if (value == null) return defaultValue;
    return value.toString();
  }

  static bool _getBool(
    Map<String, dynamic> map,
    String key, [
    bool defaultValue = false,
  ]) {
    final value = map[key];
    if (value == null) return defaultValue;
    if (value is bool) return value;
    if (value is String) {
      return value.toLowerCase() == 'true';
    }
    if (value is num) {
      return value != 0; // treat 1 as true, 0 as false
    }
    debugPrint(
      '⚠️ Unexpected bool type for key $key: $value (${value.runtimeType})',
    );
    return defaultValue;
  }

  static int _getInt(
    Map<String, dynamic> map,
    String key, [
    int defaultValue = 0,
  ]) {
    final value = map[key];
    if (value == null) return defaultValue;
    if (value is int) return value;
    if (value is double) return value.round();
    if (value is String) {
      return int.tryParse(value) ?? defaultValue;
    }
    return defaultValue;
  }

  static DateTime? _getDateTime(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value == null) return null;

    try {
      if (value is String && value.isNotEmpty) {
        return DateTime.parse(value);
      }
      if (value is DateTime) {
        return value;
      }
      // Handle Firestore Timestamp if needed
      if (value.runtimeType.toString().contains('Timestamp')) {
        return (value as dynamic).toDate() as DateTime;
      }
    } catch (e) {
      print('Error parsing DateTime for key $key: $e');
    }

    return null;
  }

  static List<String> _getStringList(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value == null) return [];

    if (value is List) {
      return value.map((e) => e.toString()).toList();
    }

    return [];
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TaskModel && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'TaskModel{id: $id, title: $title, isCompleted: $isCompleted, createdAt: $createdAt}';
  }
}
