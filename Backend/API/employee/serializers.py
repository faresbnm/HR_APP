from django.utils import timezone
from rest_framework import serializers

from interviews.models import Interview

from .models import Demande, EmployeeIntegration, InterviewFeedback, OnboardingConfig


class DemandeSerializer(serializers.ModelSerializer):
    requesterUserId = serializers.CharField(source="requester_id", read_only=True)
    dateDebut = serializers.DateTimeField(source="date_debut", required=False, allow_null=True)
    dateFin = serializers.DateTimeField(source="date_fin", required=False, allow_null=True)
    piecesJointes = serializers.JSONField(source="pieces_jointes", required=False)
    historique = serializers.JSONField(required=False)
    managerComment = serializers.CharField(source="manager_comment", required=False, allow_null=True, allow_blank=True)
    createdAt = serializers.DateTimeField(source="created_at", read_only=True)
    updatedAt = serializers.DateTimeField(source="updated_at", read_only=True)

    class Meta:
        model = Demande
        fields = [
            "id",
            "type",
            "statut",
            "priorite",
            "requesterUserId",
            "dateDebut",
            "dateFin",
            "titre",
            "description",
            "piecesJointes",
            "historique",
            "managerComment",
            "createdAt",
            "updatedAt",
        ]

    def create(self, validated_data):
        request = self.context["request"]
        historique = validated_data.get("historique")
        if not historique:
            validated_data["historique"] = [
                {
                    "titre": "Demande soumise",
                    "date": timezone.now().isoformat(),
                    "details": "Creation de la demande",
                }
            ]
        validated_data["requester"] = request.user
        return super().create(validated_data)


class EmployeeIntegrationSerializer(serializers.ModelSerializer):
    employeeId = serializers.CharField(source="employee_id", read_only=True)
    managerId = serializers.CharField(source="manager_id", read_only=True)
    employeeName = serializers.SerializerMethodField()
    managerName = serializers.SerializerMethodField()
    jobTitle = serializers.CharField(source="job_title")
    startDate = serializers.DateTimeField(source="start_date")
    avatarPath = serializers.CharField(source="avatar_path", allow_null=True, required=False)
    completedTasksCount = serializers.SerializerMethodField()
    totalTasksCount = serializers.SerializerMethodField()
    progress = serializers.SerializerMethodField()
    progressPercent = serializers.SerializerMethodField()

    class Meta:
        model = EmployeeIntegration
        fields = [
            "id",
            "employeeId",
            "managerId",
            "employeeName",
            "jobTitle",
            "department",
            "startDate",
            "managerName",
            "avatarPath",
            "status",
            "tasks",
            "comments",
            "documents",
            "trainings",
            "objectives",
            "completedTasksCount",
            "totalTasksCount",
            "progress",
            "progressPercent",
        ]

    def get_employeeName(self, obj):
        fn = getattr(obj.employee, "prenom", "") or ""
        ln = getattr(obj.employee, "nom", "") or ""
        return (f"{fn} {ln}").strip() or getattr(obj.employee, "email", "")

    def get_managerName(self, obj):
        if not obj.manager:
            return ""
        fn = getattr(obj.manager, "prenom", "") or ""
        ln = getattr(obj.manager, "nom", "") or ""
        return (f"{fn} {ln}").strip() or getattr(obj.manager, "email", "")

    def _task_counts(self, obj):
        tasks = obj.tasks or []
        done = sum(1 for t in tasks if t.get("isDone") is True)
        total = len(tasks)
        return done, total

    def get_completedTasksCount(self, obj):
        return self._task_counts(obj)[0]

    def get_totalTasksCount(self, obj):
        return self._task_counts(obj)[1]

    def get_progress(self, obj):
        done, total = self._task_counts(obj)
        if total == 0:
            return 0
        return done / total

    def get_progressPercent(self, obj):
        return round(self.get_progress(obj) * 100)


class OnboardingConfigSerializer(serializers.ModelSerializer):
    welcomeMessage = serializers.CharField(source="welcome_message")
    defaultTasks = serializers.JSONField(source="default_tasks")
    requiredDocuments = serializers.JSONField(source="required_documents")
    departmentTrainings = serializers.JSONField(source="department_trainings")
    updatedAt = serializers.DateTimeField(source="updated_at", read_only=True)

    class Meta:
        model = OnboardingConfig
        fields = [
            "welcomeMessage",
            "defaultTasks",
            "requiredDocuments",
            "departmentTrainings",
            "updatedAt",
        ]


class InterviewFeedbackSerializer(serializers.ModelSerializer):
    interviewId = serializers.UUIDField(source="interview_id")
    createdAt = serializers.DateTimeField(source="created_at", read_only=True)

    class Meta:
        model = InterviewFeedback
        fields = [
            "id",
            "interviewId",
            "rating",
            "liked",
            "improvements",
            "createdAt",
        ]

    def validate_rating(self, value):
        if value < 1 or value > 5:
            raise serializers.ValidationError("rating must be between 1 and 5.")
        return value

    def validate_interviewId(self, value):
        if not Interview.objects.filter(pk=value).exists():
            raise serializers.ValidationError("Interview not found.")
        return value

    def create(self, validated_data):
        validated_data["author"] = self.context["request"].user
        return super().create(validated_data)
