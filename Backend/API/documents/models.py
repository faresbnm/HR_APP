import os
import posixpath
import uuid
from accounts.models import User
from django.db import models


def doc_upload_path(instance, filename: str) -> str:
    # documents/<user_id>/<uuid>_<filename>
    # bulletins-paie/<user_id>/<uuid>_<filename>
    # documents-partages/<user_id>/<uuid>_<filename>
    # onboarding-documents/<user_id>/<uuid>_<filename>
    # request-Attachements/<user_id>/<demande_id>/<uuid>_<filename>
    safe_name = filename.replace("/", "_").replace("\\", "_").strip()
    if (
        instance.kind == Document.Kind.DEMANDE_ATTACHMENT
        and instance.demande_id is not None
    ):
        return posixpath.join(
            "request-Attachements",
            str(instance.owner_id),
            str(instance.demande_id),
            f"{instance.id}_{safe_name}",
        )
    if instance.kind == Document.Kind.PAYSLIP:
        return posixpath.join(
            "bulletins-paie",
            str(instance.owner_id),
            f"{instance.id}_{safe_name}",
        )
    if instance.kind == Document.Kind.SHARED_DOCUMENT:
        return posixpath.join(
            "documents-partages",
            str(instance.owner_id),
            f"{instance.id}_{safe_name}",
        )
    if instance.kind == Document.Kind.ONBOARDING_DOCUMENT:
        return posixpath.join(
            "onboarding-documents",
            str(instance.owner_id),
            f"{instance.id}_{safe_name}",
        )
    return posixpath.join(
        "documents",
        str(instance.owner_id),
        f"{instance.id}_{safe_name}",
    )


class Document(models.Model):
    class Kind(models.TextChoices):
        CV = "cv", "CV"
        DOCUMENT = "document", "Document"
        PAYSLIP = "payslip", "Bulletin de paie"
        SHARED_DOCUMENT = "shared_document", "Document partage"
        ONBOARDING_DOCUMENT = "onboarding_document", "Onboarding document"
        DEMANDE_ATTACHMENT = "demande_attachment", "Demande attachment"

    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    owner = models.ForeignKey(User, on_delete=models.CASCADE, related_name="uploaded_documents")
    kind = models.CharField(max_length=20, choices=Kind.choices)
    demande_id = models.UUIDField(null=True, blank=True, db_index=True)
    file = models.FileField(upload_to=doc_upload_path, max_length=500)

    original_name = models.CharField(max_length=255)
    mime_type = models.CharField(max_length=100, blank=True, default="")
    size = models.PositiveIntegerField(default=0)

    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    def __str__(self) -> str:
        return f"{self.kind} - {self.original_name} ({self.owner_id})"
