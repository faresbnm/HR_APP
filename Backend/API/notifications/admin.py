from django.contrib import admin

from .models import Notification


@admin.register(Notification)
class NotificationAdmin(admin.ModelAdmin):
    list_display = ("id", "recipient", "type", "category", "is_read", "created_at")
    list_filter = ("type", "category", "is_read", "created_at")
    search_fields = ("recipient__email", "title", "body")
