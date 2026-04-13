from django.contrib import admin

from .models import Demande, EmployeeIntegration, InterviewFeedback, OnboardingConfig


@admin.register(Demande)
class DemandeAdmin(admin.ModelAdmin):
    list_display = ("id", "type", "statut", "priorite", "requester", "created_at")
    list_filter = ("type", "statut", "priorite")
    search_fields = ("titre", "description", "requester__email")


@admin.register(EmployeeIntegration)
class EmployeeIntegrationAdmin(admin.ModelAdmin):
    list_display = ("id", "employee", "manager", "status", "start_date", "updated_at")
    list_filter = ("status",)
    search_fields = ("employee__email", "job_title", "department")


@admin.register(OnboardingConfig)
class OnboardingConfigAdmin(admin.ModelAdmin):
    list_display = ("id", "updated_at")


@admin.register(InterviewFeedback)
class InterviewFeedbackAdmin(admin.ModelAdmin):
    list_display = ("id", "interview", "author", "rating", "created_at")
    list_filter = ("rating",)
    search_fields = ("author__email",)

