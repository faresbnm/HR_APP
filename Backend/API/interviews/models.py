import uuid

from django.conf import settings
from django.db import models

from candidature.models import Candidature


class Interview(models.Model):
    class Mode(models.TextChoices):
        VISIO = "VISIO", "Visio"
        PRESENTIEL = "PRESENTIEL", "Presentiel"
        TELEPHONE = "TELEPHONE", "Telephone"

    class Status(models.TextChoices):
        A_PLANIFIER = "A_PLANIFIER", "A planifier"
        PLANIFIE = "PLANIFIE", "Planifie"
        TERMINE = "TERMINE", "Termine"
        ANNULE = "ANNULE", "Annule"

    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)

    candidature = models.ForeignKey(
        Candidature,
        on_delete=models.CASCADE,
        related_name="interviews",
    )
    candidate = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="interviews_as_candidate",
    )

    debut = models.DateTimeField()
    fin = models.DateTimeField()

    mode = models.CharField(max_length=20, choices=Mode.choices, default=Mode.VISIO)
    lien_ou_lieu = models.CharField(max_length=255, blank=True, default="")
    statut = models.CharField(max_length=20, choices=Status.choices, default=Status.A_PLANIFIER)

    interviewers = models.ManyToManyField(
        settings.AUTH_USER_MODEL,
        related_name="interviews_as_interviewer",
        blank=True,
    )
    message_invitation = models.TextField(blank=True, default="")
    creneaux_proposes = models.JSONField(default=list, blank=True)

    notes_interviewer = models.TextField(null=True, blank=True)
    motif_annulation = models.TextField(null=True, blank=True)

    score_soft = models.FloatField(null=True, blank=True)
    score_tech = models.FloatField(null=True, blank=True)
    score_culture = models.FloatField(null=True, blank=True)

    created_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        related_name="interviews_created",
        null=True,
        blank=True,
    )
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ["-created_at"]

    def __str__(self) -> str:
        return f"{self.candidature_id} - {self.statut}"

