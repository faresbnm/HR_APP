import uuid
from django.db import models
from organization.models import Department
from accounts.models import User


class Offer(models.Model):
    class WorkMode(models.TextChoices):
        HYBRIDE = "HYBRIDE", "Hybride"
        REMOTE = "REMOTE", "Remote"
        PRESENTIEL = "PRESENTIEL", "Présentiel"

    class ContractType(models.TextChoices):
        CDI = "CDI", "CDI"
        CDD = "CDD", "CDD"
        STAGE = "STAGE", "Stage"
        FREELANCE = "FREELANCE", "Freelance"

    class WorkTime(models.TextChoices):
        TEMPS_PLEIN = "TEMPS_PLEIN", "Temps plein"
        TEMPS_PARTIEL = "TEMPS_PARTIEL", "Temps partiel"

    class Status(models.TextChoices):
        BROUILLON = "BROUILLON", "Brouillon"
        PUBLIEE = "PUBLIEE", "Publiée"
        CLOTUREE = "CLOTUREE", "Clôturée"
        ARCHIVEE = "ARCHIVEE", "Archivée"

    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)

    titre = models.CharField(max_length=180)
    entreprise = models.CharField(max_length=180, blank=True, default="Digiwevs")
    lieu = models.CharField(max_length=180)
    categorie = models.CharField(max_length=120, blank=True, default="")

    # compétences stockées en texte (CSV), exposées en liste via serializer
    competences_csv = models.TextField(blank=True, default="")

    salaire_min_k = models.IntegerField(default=40)
    salaire_max_k = models.IntegerField(default=60)

    mode_travail = models.CharField(max_length=20, choices=WorkMode.choices, default=WorkMode.HYBRIDE)
    type_contrat = models.CharField(max_length=20, choices=ContractType.choices, default=ContractType.CDI)
    temps_travail = models.CharField(max_length=20, choices=WorkTime.choices, default=WorkTime.TEMPS_PLEIN)

    statut = models.CharField(max_length=20, choices=Status.choices, default=Status.BROUILLON)

    description = models.TextField()

    department = models.ForeignKey(Department, on_delete=models.PROTECT, related_name="offers")
    recruiter = models.ForeignKey(User, on_delete=models.PROTECT, related_name="recruited_offers")

    created_by = models.ForeignKey(User, on_delete=models.PROTECT, related_name="created_offers")
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    published_at = models.DateTimeField(null=True, blank=True)

    def __str__(self):
        return f"{self.titre} ({self.statut})"