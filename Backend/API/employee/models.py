import uuid

from django.conf import settings
from django.db import models

from interviews.models import Interview


class Demande(models.Model):
    class Type(models.TextChoices):
        CONGE = "CONGE", "Conge"
        NOTE_FRAIS = "NOTE_FRAIS", "Note de frais"
        GENERAL = "GENERAL", "General"
        # Legacy values kept for compatibility/readability on old rows
        REPLANIFICATION_ENTRETIEN = "REPLANIFICATION_ENTRETIEN", "Replanification entretien"
        ACCES_COMPTE_EMPLOYE = "ACCES_COMPTE_EMPLOYE", "Acces compte employe"
        CANDIDATURE = "CANDIDATURE", "Candidature"
        CONTRAT = "CONTRAT", "Contrat"
        AUTRE = "AUTRE", "Autre"

    class Statut(models.TextChoices):
        EN_ATTENTE = "EN_ATTENTE", "En attente"
        APPROUVEE = "APPROUVEE", "Approuvee"
        REJETEE = "REJETEE", "Rejetee"
        CORRECTION_DEMANDEE = "CORRECTION_DEMANDEE", "Correction demandee"

    class Priorite(models.TextChoices):
        BASSE = "BASSE", "Basse"
        NORMALE = "NORMALE", "Normale"
        HAUTE = "HAUTE", "Haute"

    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    type = models.CharField(max_length=40, choices=Type.choices, default=Type.GENERAL)
    statut = models.CharField(max_length=40, choices=Statut.choices, default=Statut.EN_ATTENTE)
    priorite = models.CharField(max_length=20, choices=Priorite.choices, default=Priorite.NORMALE)
    requester = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="demandes",
    )
    date_debut = models.DateTimeField(null=True, blank=True)
    date_fin = models.DateTimeField(null=True, blank=True)
    titre = models.CharField(max_length=180)
    description = models.TextField(blank=True, default="")
    pieces_jointes = models.JSONField(default=list, blank=True)
    historique = models.JSONField(default=list, blank=True)
    manager_comment = models.TextField(null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ["-created_at"]


class EmployeeIntegration(models.Model):
    class Status(models.TextChoices):
        EN_COURS = "en_cours", "En cours"
        EN_RETARD = "en_retard", "En retard"
        TERMINE = "termine", "Termine"
        ARCHIVEE = "archivee", "Archivee"

    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    employee = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="employee_integrations",
    )
    manager = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="managed_integrations",
    )
    job_title = models.CharField(max_length=120, blank=True, default="")
    department = models.CharField(max_length=120, blank=True, default="")
    start_date = models.DateTimeField()
    avatar_path = models.CharField(max_length=255, null=True, blank=True)
    status = models.CharField(max_length=20, choices=Status.choices, default=Status.EN_COURS)
    tasks = models.JSONField(default=list, blank=True)
    comments = models.JSONField(default=list, blank=True)
    documents = models.JSONField(default=list, blank=True)
    trainings = models.JSONField(default=list, blank=True)
    objectives = models.JSONField(default=list, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ["-updated_at"]


class OnboardingConfig(models.Model):
    welcome_message = models.TextField(blank=True, default="")
    default_tasks = models.JSONField(default=list, blank=True)
    required_documents = models.JSONField(default=list, blank=True)
    department_trainings = models.JSONField(default=list, blank=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        verbose_name = "Onboarding config"
        verbose_name_plural = "Onboarding config"


class InterviewFeedback(models.Model):
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    interview = models.ForeignKey(
        Interview,
        on_delete=models.CASCADE,
        related_name="feedbacks",
    )
    author = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="interview_feedbacks",
    )
    rating = models.PositiveSmallIntegerField()
    liked = models.TextField(blank=True, default="")
    improvements = models.TextField(blank=True, default="")
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        constraints = [
            models.UniqueConstraint(
                fields=["interview", "author"],
                name="uniq_interview_feedback_per_author",
            )
        ]
        ordering = ["-created_at"]
