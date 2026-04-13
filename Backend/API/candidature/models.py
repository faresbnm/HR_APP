import os
import uuid
from django.db import models
from accounts.models import User
from offers.models import Offer
from documents.models import Document


def candidature_cv_upload_path(instance, filename: str) -> str:
    safe_name = filename.replace("/", "_").replace("\\", "_")
    return os.path.join("candidatures", str(instance.candidate_id), f"{instance.id}_{safe_name}")


class Candidature(models.Model):
    class Status(models.TextChoices):
        ENVOYEE = "ENVOYEE", "Envoyée"
        QUALIFICATION_INTERNE = "QUALIFICATION_INTERNE", "Qualification interne"
        FIRST_INTERVIEW = "FIRST_INTERVIEW", "1er entretien"
        SECOND_INTERVIEW = "SECOND_INTERVIEW", "2e entretien"
        CONTRACT_PROPOSAL = "CONTRACT_PROPOSAL", "Proposition de contrat"
        CONTRACT_SIGNED = "CONTRACT_SIGNED", "Contrat signé"
        REFUSEE = "REFUSEE", "Refusée"

    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)

    offer = models.ForeignKey(Offer, on_delete=models.CASCADE, related_name="candidatures")
    candidate = models.ForeignKey(User, on_delete=models.CASCADE, related_name="candidatures")

    statut = models.CharField(max_length=40, choices=Status.choices, default=Status.ENVOYEE)

    motivation_message = models.TextField(blank=True, default="")
    quick_apply = models.BooleanField(default=True)

    # CV: soit un document déjà dans le profil, soit un fichier attaché à la candidature
    cv_document = models.ForeignKey(Document, null=True, blank=True, on_delete=models.SET_NULL, related_name="used_in_candidatures")
    cv_file = models.FileField(upload_to=candidature_cv_upload_path, null=True, blank=True)

    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        constraints = [
            models.UniqueConstraint(fields=["offer", "candidate"], name="uniq_candidate_offer_application"),
        ]

    def __str__(self) -> str:
        return f"{self.candidate_id} -> {self.offer_id} ({self.statut})"