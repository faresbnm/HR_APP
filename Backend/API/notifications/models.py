import uuid

from django.conf import settings
from django.db import models


class Notification(models.Model):
    class Category(models.TextChoices):
        APPROVALS = "approvals", "Approvals"
        UPDATES = "updates", "Updates"
        INFO = "info", "Info"
        OFFERS = "offers", "Offers"

    class Type(models.TextChoices):
        APPLICATION_SUBMITTED = "APPLICATION_SUBMITTED", "Application submitted"
        APPLICATION_STATUS_CHANGED = "APPLICATION_STATUS_CHANGED", "Application status changed"
        INTERVIEW_CREATED = "INTERVIEW_CREATED", "Interview created"
        INTERVIEW_RESCHEDULED = "INTERVIEW_RESCHEDULED", "Interview rescheduled"
        INTERVIEW_CANCELLED = "INTERVIEW_CANCELLED", "Interview cancelled"
        REQUEST_SUBMITTED = "REQUEST_SUBMITTED", "Request submitted"
        REQUEST_STATUS_CHANGED = "REQUEST_STATUS_CHANGED", "Request status changed"

    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)

    recipient = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="notifications",
    )

    title = models.CharField(max_length=180)
    body = models.TextField(blank=True, default="")

    category = models.CharField(max_length=20, choices=Category.choices, default=Category.INFO)
    type = models.CharField(max_length=60, choices=Type.choices)

    # payload libre (ids pour navigation: candidatureId, offerId, ...)
    data = models.JSONField(default=dict, blank=True)

    is_read = models.BooleanField(default=False)

    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["-created_at"]

    def __str__(self) -> str:
        return f"{self.recipient_id} - {self.type}"
