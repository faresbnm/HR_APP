import "package:dio/dio.dart";

import "../models/demande.dart";
import "../models/entretien_feedback.dart";
import "../models/integration.dart";
import "../models/onboarding_config.dart";
import "http_client.dart";

class EmployeeApiException implements Exception {
  final String message;
  EmployeeApiException(this.message);
  @override
  String toString() => message;
}

class EmployeeApi {
  EmployeeApi._();
  static final EmployeeApi instance = EmployeeApi._();

  Dio get _dio => HttpClient.instance.dio;

  String _err(dynamic data, {String fallback = "Employee API error."}) {
    if (data is Map) {
      if (data["detail"] != null) return data["detail"].toString();
      final first = data.entries.isNotEmpty ? data.entries.first.value : null;
      if (first is List && first.isNotEmpty) return first.first.toString();
    }
    return fallback;
  }

  Future<List<Demande>> listDemandes() async {
    try {
      final res = await _dio.get("/api/demandes/");
      final data = res.data;
      if (data is List) {
        return data
            .map((e) => Demande.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
      return const [];
    } on DioException catch (e) {
      throw EmployeeApiException(
        _err(e.response?.data, fallback: "Failed to list demandes."),
      );
    }
  }

  Future<Demande> createDemande({
    required DemandeType type,
    required String titre,
    required String description,
    required DemandePriorite priorite,
    DateTime? dateDebut,
    DateTime? dateFin,
    List<DemandePieceJointe> piecesJointes = const [],
  }) async {
    try {
      final res = await _dio.post(
        "/api/demandes/",
        data: {
          "type": type.name,
          "priorite": priorite.name,
          "titre": titre.trim(),
          "description": description.trim(),
          "dateDebut": dateDebut?.toIso8601String(),
          "dateFin": dateFin?.toIso8601String(),
          "piecesJointes": piecesJointes.map((e) => e.toJson()).toList(),
        },
      );
      return Demande.fromJson(Map<String, dynamic>.from(res.data));
    } on DioException catch (e) {
      throw EmployeeApiException(
        _err(e.response?.data, fallback: "Failed to create demande."),
      );
    }
  }

  Future<Demande> updateDemande({
    required String demandeId,
    String? titre,
    String? description,
    DemandePriorite? priorite,
    DemandeStatut? statut,
    String? managerComment,
    DateTime? dateDebut,
    DateTime? dateFin,
  }) async {
    try {
      final res = await _dio.patch(
        "/api/demandes/$demandeId/",
        data: {
          if (titre != null) "titre": titre.trim(),
          if (description != null) "description": description.trim(),
          if (priorite != null) "priorite": priorite.name,
          if (statut != null) "statut": statut.name,
          if (managerComment != null) "managerComment": managerComment.trim(),
          if (dateDebut != null) "dateDebut": dateDebut.toIso8601String(),
          if (dateFin != null) "dateFin": dateFin.toIso8601String(),
        },
      );
      return Demande.fromJson(Map<String, dynamic>.from(res.data));
    } on DioException catch (e) {
      throw EmployeeApiException(
        _err(e.response?.data, fallback: "Failed to update demande."),
      );
    }
  }

  Future<void> deleteDemande(String demandeId) async {
    try {
      await _dio.delete("/api/demandes/$demandeId/");
    } on DioException catch (e) {
      throw EmployeeApiException(
        _err(e.response?.data, fallback: "Failed to delete demande."),
      );
    }
  }

  Future<Demande> addDemandeJustification({
    required String demandeId,
    required String name,
    String? url,
    String? localPath,
    String? documentId,
  }) async {
    try {
      final res = await _dio.post(
        "/api/demandes/$demandeId/justification/",
        data: {
          "name": name.trim(),
          if (url != null && url.trim().isNotEmpty) "url": url.trim(),
          if (localPath != null && localPath.trim().isNotEmpty)
            "localPath": localPath.trim(),
          if (documentId != null && documentId.trim().isNotEmpty)
            "documentId": documentId.trim(),
        },
      );
      return Demande.fromJson(Map<String, dynamic>.from(res.data));
    } on DioException catch (e) {
      throw EmployeeApiException(
        _err(e.response?.data, fallback: "Failed to add justification."),
      );
    }
  }

  Future<Demande> removeDemandeJustification({
    required String demandeId,
    String? documentId,
    String? name,
  }) async {
    try {
      final res = await _dio.post(
        "/api/demandes/$demandeId/justification/remove/",
        data: {
          if (documentId != null && documentId.trim().isNotEmpty)
            "documentId": documentId.trim(),
          if (name != null && name.trim().isNotEmpty) "name": name.trim(),
        },
      );
      return Demande.fromJson(Map<String, dynamic>.from(res.data));
    } on DioException catch (e) {
      throw EmployeeApiException(
        _err(e.response?.data, fallback: "Failed to remove justification."),
      );
    }
  }

  Future<List<Integration>> listIntegrations({String? employeeId}) async {
    try {
      final res = await _dio.get(
        "/api/integrations/",
        queryParameters: {
          if (employeeId != null && employeeId.trim().isNotEmpty)
            "employeeId": employeeId.trim(),
        },
      );
      final data = res.data;
      if (data is List) {
        return data
            .map((e) => Integration.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
      return const [];
    } on DioException catch (e) {
      throw EmployeeApiException(
        _err(e.response?.data, fallback: "Failed to list integrations."),
      );
    }
  }

  Future<Integration> updateIntegrationTaskStatus({
    required String integrationId,
    required String taskId,
    required bool isDone,
  }) async {
    try {
      final res = await _dio.patch(
        "/api/integrations/$integrationId/tasks/$taskId/status/",
        data: {"isDone": isDone},
      );
      return Integration.fromJson(Map<String, dynamic>.from(res.data));
    } on DioException catch (e) {
      throw EmployeeApiException(
        _err(e.response?.data, fallback: "Failed to update integration task."),
      );
    }
  }

  Future<Integration> createIntegration({
    required String employeeId,
    required String managerId,
    required String jobTitle,
    required String department,
    required DateTime startDate,
  }) async {
    try {
      final res = await _dio.post(
        "/api/integrations/",
        data: {
          "employeeId": employeeId,
          "managerId": managerId,
          "jobTitle": jobTitle,
          "department": department,
          "startDate": startDate.toIso8601String(),
        },
      );
      return Integration.fromJson(Map<String, dynamic>.from(res.data));
    } on DioException catch (e) {
      throw EmployeeApiException(
        _err(e.response?.data, fallback: "Failed to create integration."),
      );
    }
  }

  Future<Map<String, dynamic>> getIntegrationLookups() async {
    try {
      final res = await _dio.get("/api/integrations/lookups/");
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw EmployeeApiException(
        _err(e.response?.data, fallback: "Failed to load integration lookups."),
      );
    }
  }

  Future<void> deleteIntegration({required String integrationId}) async {
    try {
      await _dio.delete("/api/integrations/$integrationId/");
    } on DioException catch (e) {
      throw EmployeeApiException(
        _err(e.response?.data, fallback: "Failed to delete integration."),
      );
    }
  }

  Future<Integration> addIntegrationTask({
    required String integrationId,
    required String title,
    required String tag,
    DateTime? dueDate,
  }) async {
    try {
      final res = await _dio.post(
        "/api/integrations/$integrationId/tasks/",
        data: {
          "title": title,
          "tag": tag,
          "dueDate": dueDate?.toIso8601String(),
        },
      );
      return Integration.fromJson(Map<String, dynamic>.from(res.data));
    } on DioException catch (e) {
      throw EmployeeApiException(
        _err(e.response?.data, fallback: "Failed to add integration task."),
      );
    }
  }

  Future<Integration> removeIntegrationTask({
    required String integrationId,
    required String taskId,
  }) async {
    try {
      final res = await _dio.delete("/api/integrations/$integrationId/tasks/$taskId/");
      return Integration.fromJson(Map<String, dynamic>.from(res.data));
    } on DioException catch (e) {
      throw EmployeeApiException(
        _err(e.response?.data, fallback: "Failed to remove integration task."),
      );
    }
  }

  Future<Integration> addIntegrationTraining({
    required String integrationId,
    required String title,
    required List<String> steps,
  }) async {
    try {
      final res = await _dio.post(
        "/api/integrations/$integrationId/trainings/",
        data: {"title": title, "steps": steps},
      );
      return Integration.fromJson(Map<String, dynamic>.from(res.data));
    } on DioException catch (e) {
      throw EmployeeApiException(
        _err(e.response?.data, fallback: "Failed to add training."),
      );
    }
  }

  Future<Integration> removeIntegrationTraining({
    required String integrationId,
    required String trainingId,
  }) async {
    try {
      final res = await _dio.delete(
        "/api/integrations/$integrationId/trainings/$trainingId/",
      );
      return Integration.fromJson(Map<String, dynamic>.from(res.data));
    } on DioException catch (e) {
      throw EmployeeApiException(
        _err(e.response?.data, fallback: "Failed to remove training."),
      );
    }
  }

  Future<Integration> advanceIntegrationTrainingStep({
    required String integrationId,
    required String trainingId,
    required int delta,
  }) async {
    try {
      final res = await _dio.patch(
        "/api/integrations/$integrationId/trainings/$trainingId/advance/",
        data: {"delta": delta},
      );
      return Integration.fromJson(Map<String, dynamic>.from(res.data));
    } on DioException catch (e) {
      throw EmployeeApiException(
        _err(e.response?.data, fallback: "Failed to advance training."),
      );
    }
  }

  Future<Integration> setIntegrationTrainingDoneSteps({
    required String integrationId,
    required String trainingId,
    required int doneSteps,
  }) async {
    try {
      final res = await _dio.patch(
        "/api/integrations/$integrationId/trainings/$trainingId/set-progress/",
        data: {"doneSteps": doneSteps},
      );
      return Integration.fromJson(Map<String, dynamic>.from(res.data));
    } on DioException catch (e) {
      throw EmployeeApiException(
        _err(e.response?.data, fallback: "Failed to set training progress."),
      );
    }
  }

  Future<Integration> addIntegrationTrainingStep({
    required String integrationId,
    required String trainingId,
    required String step,
  }) async {
    try {
      final res = await _dio.post(
        "/api/integrations/$integrationId/trainings/$trainingId/steps/",
        data: {"step": step},
      );
      return Integration.fromJson(Map<String, dynamic>.from(res.data));
    } on DioException catch (e) {
      throw EmployeeApiException(
        _err(e.response?.data, fallback: "Failed to add training step."),
      );
    }
  }

  Future<Integration> updateIntegrationTrainingStep({
    required String integrationId,
    required String trainingId,
    required int stepIndex,
    required String step,
  }) async {
    try {
      final res = await _dio.patch(
        "/api/integrations/$integrationId/trainings/$trainingId/steps/$stepIndex/",
        data: {"step": step},
      );
      return Integration.fromJson(Map<String, dynamic>.from(res.data));
    } on DioException catch (e) {
      throw EmployeeApiException(
        _err(e.response?.data, fallback: "Failed to update training step."),
      );
    }
  }

  Future<Integration> removeIntegrationTrainingStep({
    required String integrationId,
    required String trainingId,
    required int stepIndex,
  }) async {
    try {
      final res = await _dio.delete(
        "/api/integrations/$integrationId/trainings/$trainingId/steps/$stepIndex/",
      );
      return Integration.fromJson(Map<String, dynamic>.from(res.data));
    } on DioException catch (e) {
      throw EmployeeApiException(
        _err(e.response?.data, fallback: "Failed to remove training step."),
      );
    }
  }

  Future<Integration> updateIntegrationObjective({
    required String integrationId,
    required int days,
    String? title,
    double? progress,
  }) async {
    try {
      final res = await _dio.patch(
        "/api/integrations/$integrationId/objectives/$days/",
        data: {
          if (title != null) "title": title,
          if (progress != null) "progress": progress,
        },
      );
      return Integration.fromJson(Map<String, dynamic>.from(res.data));
    } on DioException catch (e) {
      throw EmployeeApiException(
        _err(e.response?.data, fallback: "Failed to update objective."),
      );
    }
  }

  Future<Integration> addIntegrationComment({
    required String integrationId,
    required String message,
  }) async {
    try {
      final res = await _dio.post(
        "/api/integrations/$integrationId/comments/",
        data: {"message": message.trim()},
      );
      return Integration.fromJson(Map<String, dynamic>.from(res.data));
    } on DioException catch (e) {
      throw EmployeeApiException(
        _err(e.response?.data, fallback: "Failed to add integration comment."),
      );
    }
  }

  Future<OnboardingConfig> getOnboardingConfig() async {
    try {
      final res = await _dio.get("/api/onboarding-config/current/");
      return OnboardingConfig.fromJson(Map<String, dynamic>.from(res.data));
    } on DioException catch (e) {
      throw EmployeeApiException(
        _err(e.response?.data, fallback: "Failed to fetch onboarding config."),
      );
    }
  }

  Future<OnboardingConfig> updateOnboardingConfig(
    Map<String, dynamic> payload, {
    bool partial = true,
  }) async {
    try {
      final res = partial
          ? await _dio.patch("/api/onboarding-config/current/", data: payload)
          : await _dio.put("/api/onboarding-config/current/", data: payload);
      return OnboardingConfig.fromJson(Map<String, dynamic>.from(res.data));
    } on DioException catch (e) {
      throw EmployeeApiException(
        _err(e.response?.data, fallback: "Failed to update onboarding config."),
      );
    }
  }

  Future<List<EntretienFeedback>> listInterviewFeedbacks({
    String? interviewId,
  }) async {
    try {
      final res = await _dio.get(
        "/api/interview-feedbacks/",
        queryParameters: {
          if (interviewId != null && interviewId.trim().isNotEmpty)
            "interviewId": interviewId.trim(),
        },
      );
      final data = res.data;
      if (data is List) {
        return data
            .map(
              (e) => EntretienFeedback.fromJson(Map<String, dynamic>.from(e)),
            )
            .toList();
      }
      return const [];
    } on DioException catch (e) {
      throw EmployeeApiException(
        _err(e.response?.data, fallback: "Failed to list interview feedbacks."),
      );
    }
  }

  Future<EntretienFeedback> createInterviewFeedback({
    required String interviewId,
    required int rating,
    required String liked,
    required String improvements,
  }) async {
    try {
      final res = await _dio.post(
        "/api/interview-feedbacks/",
        data: {
          "interviewId": interviewId,
          "rating": rating,
          "liked": liked.trim(),
          "improvements": improvements.trim(),
        },
      );
      return EntretienFeedback.fromJson(Map<String, dynamic>.from(res.data));
    } on DioException catch (e) {
      throw EmployeeApiException(
        _err(
          e.response?.data,
          fallback: "Failed to create interview feedback.",
        ),
      );
    }
  }
}
