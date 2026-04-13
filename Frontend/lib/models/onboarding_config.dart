class OnboardingConfigTask {
  final String id;
  final String title;
  final String subtitle;
  final bool required;
  final String ownerTag;
  final bool doneByDefault;

  const OnboardingConfigTask({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.required,
    required this.ownerTag,
    required this.doneByDefault,
  });

  OnboardingConfigTask copyWith({
    String? id,
    String? title,
    String? subtitle,
    bool? required,
    String? ownerTag,
    bool? doneByDefault,
  }) {
    return OnboardingConfigTask(
      id: id ?? this.id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      required: required ?? this.required,
      ownerTag: ownerTag ?? this.ownerTag,
      doneByDefault: doneByDefault ?? this.doneByDefault,
    );
  }

  factory OnboardingConfigTask.fromJson(Map<String, dynamic> json) {
    return OnboardingConfigTask(
      id: (json["id"] ?? "").toString(),
      title: (json["title"] ?? "").toString(),
      subtitle: (json["subtitle"] ?? "").toString(),
      required: json["required"] == true,
      ownerTag: (json["ownerTag"] ?? "").toString(),
      doneByDefault: json["doneByDefault"] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        "id": id,
        "title": title,
        "subtitle": subtitle,
        "required": required,
        "ownerTag": ownerTag,
        "doneByDefault": doneByDefault,
      };
}

class OnboardingConfigDocument {
  final String id;
  final String label;
  final String iconKey;

  const OnboardingConfigDocument({
    required this.id,
    required this.label,
    required this.iconKey,
  });

  OnboardingConfigDocument copyWith({
    String? id,
    String? label,
    String? iconKey,
  }) {
    return OnboardingConfigDocument(
      id: id ?? this.id,
      label: label ?? this.label,
      iconKey: iconKey ?? this.iconKey,
    );
  }

  factory OnboardingConfigDocument.fromJson(Map<String, dynamic> json) {
    return OnboardingConfigDocument(
      id: (json["id"] ?? "").toString(),
      label: (json["label"] ?? "").toString(),
      iconKey: (json["iconKey"] ?? "").toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        "id": id,
        "label": label,
        "iconKey": iconKey,
      };
}

class OnboardingDepartmentTraining {
  final String id;
  final String department;
  final int modules;
  final bool highlighted;
  final String iconKey;

  const OnboardingDepartmentTraining({
    required this.id,
    required this.department,
    required this.modules,
    required this.highlighted,
    required this.iconKey,
  });

  OnboardingDepartmentTraining copyWith({
    String? id,
    String? department,
    int? modules,
    bool? highlighted,
    String? iconKey,
  }) {
    return OnboardingDepartmentTraining(
      id: id ?? this.id,
      department: department ?? this.department,
      modules: modules ?? this.modules,
      highlighted: highlighted ?? this.highlighted,
      iconKey: iconKey ?? this.iconKey,
    );
  }

  factory OnboardingDepartmentTraining.fromJson(Map<String, dynamic> json) {
    return OnboardingDepartmentTraining(
      id: (json["id"] ?? "").toString(),
      department: (json["department"] ?? "").toString(),
      modules: (json["modules"] is num)
          ? (json["modules"] as num).toInt()
          : int.tryParse((json["modules"] ?? "").toString()) ?? 0,
      highlighted: json["highlighted"] == true,
      iconKey: (json["iconKey"] ?? "").toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        "id": id,
        "department": department,
        "modules": modules,
        "highlighted": highlighted,
        "iconKey": iconKey,
      };
}

class OnboardingConfig {
  final String welcomeMessage;
  final List<OnboardingConfigTask> defaultTasks;
  final List<OnboardingConfigDocument> requiredDocuments;
  final List<OnboardingDepartmentTraining> departmentTrainings;
  final DateTime updatedAt;

  const OnboardingConfig({
    required this.welcomeMessage,
    required this.defaultTasks,
    required this.requiredDocuments,
    required this.departmentTrainings,
    required this.updatedAt,
  });

  OnboardingConfig copyWith({
    String? welcomeMessage,
    List<OnboardingConfigTask>? defaultTasks,
    List<OnboardingConfigDocument>? requiredDocuments,
    List<OnboardingDepartmentTraining>? departmentTrainings,
    DateTime? updatedAt,
  }) {
    return OnboardingConfig(
      welcomeMessage: welcomeMessage ?? this.welcomeMessage,
      defaultTasks: defaultTasks ?? this.defaultTasks,
      requiredDocuments: requiredDocuments ?? this.requiredDocuments,
      departmentTrainings: departmentTrainings ?? this.departmentTrainings,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory OnboardingConfig.fromJson(Map<String, dynamic> json) {
    final rawTasks = json["defaultTasks"];
    final rawDocs = json["requiredDocuments"];
    final rawTrainings = json["departmentTrainings"];
    return OnboardingConfig(
      welcomeMessage: (json["welcomeMessage"] ?? "").toString(),
      defaultTasks: rawTasks is List
          ? rawTasks
              .whereType<Map>()
              .map((e) => OnboardingConfigTask.fromJson(
                  Map<String, dynamic>.from(e)))
              .toList()
          : const [],
      requiredDocuments: rawDocs is List
          ? rawDocs
              .whereType<Map>()
              .map((e) => OnboardingConfigDocument.fromJson(
                  Map<String, dynamic>.from(e)))
              .toList()
          : const [],
      departmentTrainings: rawTrainings is List
          ? rawTrainings
              .whereType<Map>()
              .map((e) => OnboardingDepartmentTraining.fromJson(
                  Map<String, dynamic>.from(e)))
              .toList()
          : const [],
      updatedAt: DateTime.tryParse((json["updatedAt"] ?? "").toString()) ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  Map<String, dynamic> toJson() => {
        "welcomeMessage": welcomeMessage,
        "defaultTasks": defaultTasks.map((e) => e.toJson()).toList(),
        "requiredDocuments": requiredDocuments.map((e) => e.toJson()).toList(),
        "departmentTrainings":
            departmentTrainings.map((e) => e.toJson()).toList(),
        "updatedAt": updatedAt.toIso8601String(),
      };
}
