import 'dart:convert';

class User {
  final int id;
  final String name;
  final String email;

  User({required this.id, required this.name, required this.email});

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      email: json['email'] ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
      };
}

class Task {
  final int id;
  final int userId;
  final String title;
  final String description;
  final String priority;
  final DateTime? dueDate;
  final String category;
  final bool isCompleted;
  final DateTime? completedAt;
  final DateTime createdAt;

  Task({
    required this.id,
    required this.userId,
    required this.title,
    required this.description,
    required this.priority,
    this.dueDate,
    required this.category,
    required this.isCompleted,
    this.completedAt,
    required this.createdAt,
  });

  factory Task.fromJson(Map<String, dynamic> json) {
    return Task(
      id: json['id'] ?? 0,
      userId: json['user_id'] ?? 0,
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      priority: json['priority'] ?? 'medium',
      dueDate: json['due_date'] != null ? DateTime.parse(json['due_date']) : null,
      category: json['category'] ?? 'inbox',
      isCompleted: json['is_completed'] ?? false,
      completedAt: json['completed_at'] != null ? DateTime.parse(json['completed_at']) : null,
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at']) : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'title': title,
        'description': description,
        'priority': priority,
        'due_date': dueDate?.toIso8601String(),
        'category': category,
        'is_completed': isCompleted,
        'completed_at': completedAt?.toIso8601String(),
      };
}

class Reminder {
  final int id;
  final int userId;
  final String title;
  final String message;
  final String type;
  final DateTime triggerTime;
  final int intervalDays;
  final bool isActive;
  final int snoozeCount;

  Reminder({
    required this.id,
    required this.userId,
    required this.title,
    required this.message,
    required this.type,
    required this.triggerTime,
    required this.intervalDays,
    required this.isActive,
    required this.snoozeCount,
  });

  factory Reminder.fromJson(Map<String, dynamic> json) {
    return Reminder(
      id: json['id'] ?? 0,
      userId: json['user_id'] ?? 0,
      title: json['title'] ?? '',
      message: json['message'] ?? '',
      type: json['type'] ?? 'once',
      triggerTime: json['trigger_time'] != null ? DateTime.parse(json['trigger_time']).toLocal() : DateTime.now(),
      intervalDays: json['interval_days'] ?? 0,
      isActive: json['is_active'] ?? true,
      snoozeCount: json['snooze_count'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'title': title,
        'message': message,
        'type': type,
        'trigger_time': triggerTime.toIso8601String(),
        'interval_days': intervalDays,
        'is_active': isActive,
        'snooze_count': snoozeCount,
      };
}

class Transaction {
  final int id;
  final int userId;
  final String type; // income, expense, transfer
  final double amount;
  final String category;
  final String notes;
  final DateTime date;

  Transaction({
    required this.id,
    required this.userId,
    required this.type,
    required this.amount,
    required this.category,
    required this.notes,
    required this.date,
  });

  factory Transaction.fromJson(Map<String, dynamic> json) {
    return Transaction(
      id: json['id'] ?? 0,
      userId: json['user_id'] ?? 0,
      type: json['type'] ?? 'expense',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      category: json['category'] ?? 'general',
      notes: json['notes'] ?? '',
      date: json['date'] != null ? DateTime.parse(json['date']) : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'type': type,
        'amount': amount,
        'category': category,
        'notes': notes,
        'date': date.toIso8601String(),
      };
}

class Habit {
  final int id;
  final int userId;
  final String name;
  final String frequency;
  final int streak;
  final int bestStreak;
  final List<HabitLog> logs;

  Habit({
    required this.id,
    required this.userId,
    required this.name,
    required this.frequency,
    required this.streak,
    required this.bestStreak,
    required this.logs,
  });

  factory Habit.fromJson(Map<String, dynamic> json) {
    var list = json['logs'] as List?;
    List<HabitLog> logList = list != null ? list.map((i) => HabitLog.fromJson(i)).toList() : [];

    return Habit(
      id: json['id'] ?? 0,
      userId: json['user_id'] ?? 0,
      name: json['name'] ?? '',
      frequency: json['frequency'] ?? 'daily',
      streak: json['streak'] ?? 0,
      bestStreak: json['best_streak'] ?? 0,
      logs: logList,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'name': name,
        'frequency': frequency,
      };
}

class HabitLog {
  final int id;
  final int habitId;
  final String date; // YYYY-MM-DD

  HabitLog({required this.id, required this.habitId, required this.date});

  factory HabitLog.fromJson(Map<String, dynamic> json) {
    return HabitLog(
      id: json['id'] ?? 0,
      habitId: json['habit_id'] ?? 0,
      date: json['date'] ?? '',
    );
  }
}

class Note {
  final int id;
  final int userId;
  final String title;
  final String content;
  final bool isPinned;
  final bool isArchived;
  final String color;
  final DateTime createdAt;
  final DateTime updatedAt;

  Note({
    required this.id,
    required this.userId,
    required this.title,
    required this.content,
    required this.isPinned,
    required this.isArchived,
    required this.color,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Note.fromJson(Map<String, dynamic> json) {
    return Note(
      id: json['id'] ?? 0,
      userId: json['user_id'] ?? 0,
      title: json['title'] ?? '',
      content: json['content'] ?? '',
      isPinned: json['is_pinned'] ?? false,
      isArchived: json['is_archived'] ?? false,
      color: json['color'] ?? '#ffffff',
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at']) : DateTime.now(),
      updatedAt: json['updated_at'] != null ? DateTime.parse(json['updated_at']) : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'title': title,
        'content': content,
        'is_pinned': isPinned,
        'is_archived': isArchived,
        'color': color,
      };
}

class Vehicle {
  final int id;
  final int userId;
  final String name;
  final String licensePlate;
  final int odometer;
  final int lastServiceOdo;
  final int nextServiceOdo;
  final int oilChangeDueOdo;
  final DateTime? taxExpiry;
  final DateTime? stnkExpiry;
  final DateTime? simExpiry;

  Vehicle({
    required this.id,
    required this.userId,
    required this.name,
    required this.licensePlate,
    required this.odometer,
    required this.lastServiceOdo,
    required this.nextServiceOdo,
    required this.oilChangeDueOdo,
    this.taxExpiry,
    this.stnkExpiry,
    this.simExpiry,
  });

  factory Vehicle.fromJson(Map<String, dynamic> json) {
    return Vehicle(
      id: json['id'] ?? 0,
      userId: json['user_id'] ?? 0,
      name: json['name'] ?? '',
      licensePlate: json['license_plate'] ?? '',
      odometer: json['odometer'] ?? 0,
      lastServiceOdo: json['last_service_odo'] ?? 0,
      nextServiceOdo: json['next_service_odo'] ?? 0,
      oilChangeDueOdo: json['oil_change_due_odo'] ?? 0,
      taxExpiry: json['tax_expiry'] != null ? DateTime.parse(json['tax_expiry']) : null,
      stnkExpiry: json['stnk_expiry'] != null ? DateTime.parse(json['stnk_expiry']) : null,
      simExpiry: json['sim_expiry'] != null ? DateTime.parse(json['sim_expiry']) : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'name': name,
        'license_plate': licensePlate,
        'odometer': odometer,
        'last_service_odo': lastServiceOdo,
        'next_service_odo': nextServiceOdo,
        'oil_change_due_odo': oilChangeDueOdo,
        'tax_expiry': taxExpiry?.toIso8601String(),
        'stnk_expiry': stnkExpiry?.toIso8601String(),
        'sim_expiry': simExpiry?.toIso8601String(),
      };
}

class HealthRecord {
  final int id;
  final int userId;
  final DateTime? startDate;
  final DateTime? endDate;
  final int cycleLength;
  final int periodLength;
  final String symptoms;
  final String mood;
  final int waterIntake;
  final DateTime date;

  HealthRecord({
    required this.id,
    required this.userId,
    this.startDate,
    this.endDate,
    required this.cycleLength,
    required this.periodLength,
    required this.symptoms,
    required this.mood,
    required this.waterIntake,
    required this.date,
  });

  factory HealthRecord.fromJson(Map<String, dynamic> json) {
    return HealthRecord(
      id: json['id'] ?? 0,
      userId: json['user_id'] ?? 0,
      startDate: json['start_date'] != null ? DateTime.parse(json['start_date']) : null,
      endDate: json['end_date'] != null ? DateTime.parse(json['end_date']) : null,
      cycleLength: json['cycle_length'] ?? 28,
      periodLength: json['period_length'] ?? 5,
      symptoms: json['symptoms'] ?? '',
      mood: json['mood'] ?? '',
      waterIntake: json['water_intake'] ?? 0,
      date: json['date'] != null ? DateTime.parse(json['date']) : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'start_date': startDate?.toIso8601String(),
        'end_date': endDate?.toIso8601String(),
        'cycle_length': cycleLength,
        'period_length': periodLength,
        'symptoms': symptoms,
        'mood': mood,
        'water_intake': waterIntake,
        'date': date.toIso8601String(),
      };
}

class Document {
  final int id;
  final int userId;
  final String type;
  final String title;
  final String docNumber;
  final DateTime? expiryDate;
  final String filePath;
  final bool isEncrypted;

  Document({
    required this.id,
    required this.userId,
    required this.type,
    required this.title,
    required this.docNumber,
    this.expiryDate,
    required this.filePath,
    required this.isEncrypted,
  });

  factory Document.fromJson(Map<String, dynamic> json) {
    return Document(
      id: json['id'] ?? 0,
      userId: json['user_id'] ?? 0,
      type: json['type'] ?? '',
      title: json['title'] ?? '',
      docNumber: json['doc_number'] ?? '',
      expiryDate: json['expiry_date'] != null ? DateTime.parse(json['expiry_date']) : null,
      filePath: json['file_path'] ?? '',
      isEncrypted: json['is_encrypted'] ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'type': type,
        'title': title,
        'doc_number': docNumber,
        'expiry_date': expiryDate?.toIso8601String(),
        'file_path': filePath,
        'is_encrypted': isEncrypted,
      };
}
