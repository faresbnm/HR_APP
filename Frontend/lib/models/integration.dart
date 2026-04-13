import 'dart:convert';

enum IntegrationStatus {
  enCours,
  enRetard,
  termine,
  archivee,
}

extension IntegrationStatusX on IntegrationStatus {
  String get label {
    switch (this) {
      case IntegrationStatus.enCours:
        return 'EN COURS';
      case IntegrationStatus.enRetard:
        return 'EN RETARD';
      case IntegrationStatus.termine:
        return 'TERMINÉ';
      case IntegrationStatus.archivee:
        return 'ARCHIVÉ';
    }
  }

  String get apiValue {
    switch (this) {
      case IntegrationStatus.enCours:
        return 'en_cours';
      case IntegrationStatus.enRetard:
        return 'en_retard';
      case IntegrationStatus.termine:
        return 'termine';
      case IntegrationStatus.archivee:
        return 'archivee';
    }
  }

  static IntegrationStatus fromApiValue(String? value) {
    switch (value) {
      case 'en_retard':
        return IntegrationStatus.enRetard;
      case 'termine':
        return IntegrationStatus.termine;
      case 'archivee':
        return IntegrationStatus.archivee;
      case 'en_cours':
      default:
        return IntegrationStatus.enCours;
    }
  }
}

class IntegrationTask {
  final String id;
  final String title;
  final String tag; // RH, IT, MANAGER, EMPLOYEE...
  final DateTime? dueDate;
  final DateTime? completedAt;
  final bool isDone;

  const IntegrationTask({
    required this.id,
    required this.title,
    required this.tag,
    this.dueDate,
    this.completedAt,
    this.isDone = false,
  });

  IntegrationTask copyWith({
    String? id,
    String? title,
    String? tag,
    DateTime? dueDate,
    DateTime? completedAt,
    bool? isDone,
    bool clearDueDate = false,
    bool clearCompletedAt = false,
  }) {
    return IntegrationTask(
      id: id ?? this.id,
      title: title ?? this.title,
      tag: tag ?? this.tag,
      dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
      isDone: isDone ?? this.isDone,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'tag': tag,
        'dueDate': dueDate?.toIso8601String(),
        'completedAt': completedAt?.toIso8601String(),
        'isDone': isDone,
      };

  factory IntegrationTask.fromJson(Map<String, dynamic> json) {
    return IntegrationTask(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      tag: (json['tag'] ?? 'RH').toString(),
      dueDate: json['dueDate'] != null
          ? DateTime.tryParse(json['dueDate'].toString())
          : null,
      completedAt: json['completedAt'] != null
          ? DateTime.tryParse(json['completedAt'].toString())
          : null,
      isDone: json['isDone'] == true,
    );
  }
}

class IntegrationComment {
  final String id;
  final String authorName;
  final String authorRole; // EMPLOYE / MANAGER / ADMIN
  final String message;
  final DateTime createdAt;

  const IntegrationComment({
    required this.id,
    required this.authorName,
    required this.authorRole,
    required this.message,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'authorName': authorName,
        'authorRole': authorRole,
        'message': message,
        'createdAt': createdAt.toIso8601String(),
      };

  factory IntegrationComment.fromJson(Map<String, dynamic> json) {
    return IntegrationComment(
      id: (json['id'] ?? '').toString(),
      authorName: (json['authorName'] ?? '').toString(),
      authorRole: (json['authorRole'] ?? '').toString(),
      message: (json['message'] ?? '').toString(),
      createdAt:
          DateTime.tryParse((json['createdAt'] ?? '').toString()) ?? DateTime.now(),
    );
  }
}

class IntegrationDocument {
  final String id;
  final String name;
  final String uploadedBy;
  final DateTime uploadedAt;

  const IntegrationDocument({
    required this.id,
    required this.name,
    required this.uploadedBy,
    required this.uploadedAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'uploadedBy': uploadedBy,
        'uploadedAt': uploadedAt.toIso8601String(),
      };

  factory IntegrationDocument.fromJson(Map<String, dynamic> json) {
    return IntegrationDocument(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      uploadedBy: (json['uploadedBy'] ?? '').toString(),
      uploadedAt:
          DateTime.tryParse((json['uploadedAt'] ?? '').toString()) ?? DateTime.now(),
    );
  }
}

enum IntegrationTrainingStatus { notStarted, inProgress, completed }

extension IntegrationTrainingStatusX on IntegrationTrainingStatus {
  String get label {
    switch (this) {
      case IntegrationTrainingStatus.notStarted:
        return 'Non commencée';
      case IntegrationTrainingStatus.inProgress:
        return 'En cours';
      case IntegrationTrainingStatus.completed:
        return 'Terminée';
    }
  }

  String get apiValue {
    switch (this) {
      case IntegrationTrainingStatus.notStarted:
        return 'not_started';
      case IntegrationTrainingStatus.inProgress:
        return 'in_progress';
      case IntegrationTrainingStatus.completed:
        return 'completed';
    }
  }

  static IntegrationTrainingStatus fromApiValue(String? value) {
    switch (value) {
      case 'in_progress':
        return IntegrationTrainingStatus.inProgress;
      case 'completed':
        return IntegrationTrainingStatus.completed;
      case 'not_started':
      default:
        return IntegrationTrainingStatus.notStarted;
    }
  }
}

class IntegrationTraining {
  final String id;
  final String title;
  final List<String> steps;
  final int doneSteps;
  final IntegrationTrainingStatus status;

  const IntegrationTraining({
    required this.id,
    required this.title,
    required this.steps,
    this.doneSteps = 0,
    this.status = IntegrationTrainingStatus.notStarted,
  });

  int get totalSteps => steps.length;

  double get progress {
    if (steps.isEmpty) return 0;
    final bounded = doneSteps.clamp(0, steps.length);
    return bounded / steps.length;
  }

  int get progressPercent => (progress * 100).round();

  IntegrationTraining copyWith({
    String? id,
    String? title,
    List<String>? steps,
    int? doneSteps,
    IntegrationTrainingStatus? status,
  }) {
    return IntegrationTraining(
      id: id ?? this.id,
      title: title ?? this.title,
      steps: steps ?? this.steps,
      doneSteps: doneSteps ?? this.doneSteps,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'steps': steps,
        'doneSteps': doneSteps,
        'status': status.apiValue,
      };

  factory IntegrationTraining.fromJson(Map<String, dynamic> json) {
    final rawSteps = (json['steps'] as List?) ?? const [];
    return IntegrationTraining(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      steps: rawSteps.map((e) => e.toString()).toList(),
      doneSteps: (json['doneSteps'] as num?)?.toInt() ?? 0,
      status:
          IntegrationTrainingStatusX.fromApiValue(json['status']?.toString()),
    );
  }
}

class IntegrationObjective {
  final String id;
  final int days;
  final String title;
  final double progress;

  const IntegrationObjective({
    required this.id,
    required this.days,
    required this.title,
    this.progress = 0,
  });

  IntegrationObjective copyWith({
    String? id,
    int? days,
    String? title,
    double? progress,
  }) {
    return IntegrationObjective(
      id: id ?? this.id,
      days: days ?? this.days,
      title: title ?? this.title,
      progress: progress ?? this.progress,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'days': days,
        'title': title,
        'progress': progress,
      };

  factory IntegrationObjective.fromJson(Map<String, dynamic> json) {
    return IntegrationObjective(
      id: (json['id'] ?? '').toString(),
      days: (json['days'] as num?)?.toInt() ?? 0,
      title: (json['title'] ?? '').toString(),
      progress: (json['progress'] as num?)?.toDouble() ?? 0,
    );
  }
}

class Integration {
  final String id;
  final String? employeeId;
  final String? managerId;
  final String employeeName;
  final String jobTitle;
  final String department;
  final DateTime startDate;
  final String managerName;
  final String? avatarPath; // asset local ou url plus tard
  final IntegrationStatus status;
  final List<IntegrationTask> tasks;

  // Nouveau: commentaires & documents (pour manager/employé)
  final List<IntegrationComment> comments;
  final List<IntegrationDocument> documents;
  final List<IntegrationTraining> trainings;
  final List<IntegrationObjective> objectives;

  const Integration({
    required this.id,
    this.employeeId,
    this.managerId,
    required this.employeeName,
    required this.jobTitle,
    required this.department,
    required this.startDate,
    required this.managerName,
    required this.status,
    required this.tasks,
    this.avatarPath,
    this.comments = const [],
    this.documents = const [],
    this.trainings = const [],
    this.objectives = const [],
  });

  int get completedTasksCount => tasks.where((t) => t.isDone).length;

  int get totalTasksCount => tasks.length;

  double get progress {
    if (tasks.isEmpty) return 0;
    return completedTasksCount / totalTasksCount;
  }

  int get progressPercent => (progress * 100).round();

  bool get isArchived => status == IntegrationStatus.archivee;

  Integration copyWith({
    String? id,
    String? employeeId,
    String? managerId,
    String? employeeName,
    String? jobTitle,
    String? department,
    DateTime? startDate,
    String? managerName,
    String? avatarPath,
    IntegrationStatus? status,
    List<IntegrationTask>? tasks,
    List<IntegrationComment>? comments,
    List<IntegrationDocument>? documents,
    List<IntegrationTraining>? trainings,
    List<IntegrationObjective>? objectives,
  }) {
    return Integration(
      id: id ?? this.id,
      employeeId: employeeId ?? this.employeeId,
      managerId: managerId ?? this.managerId,
      employeeName: employeeName ?? this.employeeName,
      jobTitle: jobTitle ?? this.jobTitle,
      department: department ?? this.department,
      startDate: startDate ?? this.startDate,
      managerName: managerName ?? this.managerName,
      avatarPath: avatarPath ?? this.avatarPath,
      status: status ?? this.status,
      tasks: tasks ?? this.tasks,
      comments: comments ?? this.comments,
      documents: documents ?? this.documents,
      trainings: trainings ?? this.trainings,
      objectives: objectives ?? this.objectives,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'employeeId': employeeId,
        'managerId': managerId,
        'employeeName': employeeName,
        'jobTitle': jobTitle,
        'department': department,
        'startDate': startDate.toIso8601String(),
        'managerName': managerName,
        'avatarPath': avatarPath,
        'status': status.apiValue,
        'tasks': tasks.map((e) => e.toJson()).toList(),
        'comments': comments.map((e) => e.toJson()).toList(),
        'documents': documents.map((e) => e.toJson()).toList(),
        'trainings': trainings.map((e) => e.toJson()).toList(),
        'objectives': objectives.map((e) => e.toJson()).toList(),
      };

  factory Integration.fromJson(Map<String, dynamic> json) {
    final rawTasks = (json['tasks'] as List?) ?? const [];
    final rawComments = (json['comments'] as List?) ?? const [];
    final rawDocs = (json['documents'] as List?) ?? const [];
    final rawTrainings = (json['trainings'] as List?) ?? const [];
    final rawObjectives = (json['objectives'] as List?) ?? const [];

    return Integration(
      id: (json['id'] ?? '').toString(),
      employeeId: json['employeeId']?.toString(),
      managerId: json['managerId']?.toString(),
      employeeName: (json['employeeName'] ?? '').toString(),
      jobTitle: (json['jobTitle'] ?? '').toString(),
      department: (json['department'] ?? '').toString(),
      startDate:
          DateTime.tryParse((json['startDate'] ?? '').toString()) ?? DateTime.now(),
      managerName: (json['managerName'] ?? '').toString(),
      avatarPath: json['avatarPath']?.toString(),
      status: IntegrationStatusX.fromApiValue(json['status']?.toString()),
      tasks: rawTasks
          .whereType<Map>()
          .map((e) => IntegrationTask.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      comments: rawComments
          .whereType<Map>()
          .map((e) => IntegrationComment.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      documents: rawDocs
          .whereType<Map>()
          .map((e) => IntegrationDocument.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      trainings: rawTrainings
          .whereType<Map>()
          .map((e) => IntegrationTraining.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      objectives: rawObjectives
          .whereType<Map>()
          .map((e) => IntegrationObjective.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }

  // Optionnel: export/import simple (debug)
  String toJsonString() => jsonEncode(toJson());

  static Integration fromJsonString(String s) =>
      Integration.fromJson(jsonDecode(s) as Map<String, dynamic>);
}
