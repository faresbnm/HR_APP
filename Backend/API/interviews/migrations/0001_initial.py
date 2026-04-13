from django.conf import settings
from django.db import migrations, models
import django.db.models.deletion
import uuid


class Migration(migrations.Migration):
    initial = True

    dependencies = [
        ("candidature", "0001_initial"),
        migrations.swappable_dependency(settings.AUTH_USER_MODEL),
    ]

    operations = [
        migrations.CreateModel(
            name="Interview",
            fields=[
                ("id", models.UUIDField(default=uuid.uuid4, editable=False, primary_key=True, serialize=False)),
                ("debut", models.DateTimeField()),
                ("fin", models.DateTimeField()),
                (
                    "mode",
                    models.CharField(
                        choices=[("VISIO", "Visio"), ("PRESENTIEL", "Presentiel"), ("TELEPHONE", "Telephone")],
                        default="VISIO",
                        max_length=20,
                    ),
                ),
                ("lien_ou_lieu", models.CharField(blank=True, default="", max_length=255)),
                (
                    "statut",
                    models.CharField(
                        choices=[
                            ("A_PLANIFIER", "A planifier"),
                            ("PLANIFIE", "Planifie"),
                            ("TERMINE", "Termine"),
                            ("ANNULE", "Annule"),
                        ],
                        default="A_PLANIFIER",
                        max_length=20,
                    ),
                ),
                ("message_invitation", models.TextField(blank=True, default="")),
                ("creneaux_proposes", models.JSONField(blank=True, default=list)),
                ("notes_interviewer", models.TextField(blank=True, null=True)),
                ("motif_annulation", models.TextField(blank=True, null=True)),
                ("score_soft", models.FloatField(blank=True, null=True)),
                ("score_tech", models.FloatField(blank=True, null=True)),
                ("score_culture", models.FloatField(blank=True, null=True)),
                ("created_at", models.DateTimeField(auto_now_add=True)),
                ("updated_at", models.DateTimeField(auto_now=True)),
                (
                    "candidate",
                    models.ForeignKey(
                        on_delete=django.db.models.deletion.CASCADE,
                        related_name="interviews_as_candidate",
                        to=settings.AUTH_USER_MODEL,
                    ),
                ),
                (
                    "candidature",
                    models.ForeignKey(
                        on_delete=django.db.models.deletion.CASCADE,
                        related_name="interviews",
                        to="candidature.candidature",
                    ),
                ),
                (
                    "created_by",
                    models.ForeignKey(
                        blank=True,
                        null=True,
                        on_delete=django.db.models.deletion.SET_NULL,
                        related_name="interviews_created",
                        to=settings.AUTH_USER_MODEL,
                    ),
                ),
                (
                    "interviewers",
                    models.ManyToManyField(
                        blank=True,
                        related_name="interviews_as_interviewer",
                        to=settings.AUTH_USER_MODEL,
                    ),
                ),
            ],
            options={"ordering": ["-created_at"]},
        ),
    ]

