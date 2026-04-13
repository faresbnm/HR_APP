from django.contrib import admin

from .models import Interview


@admin.register(Interview)
class InterviewAdmin(admin.ModelAdmin):
    list_display = ("id", "candidature", "candidate", "statut", "mode", "debut", "fin", "created_at")
    list_filter = ("statut", "mode", "created_at")
    search_fields = ("id", "candidature__id", "candidate__email", "candidate__nom", "candidate__prenom")
    filter_horizontal = ("interviewers",)

