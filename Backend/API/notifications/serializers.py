from rest_framework import serializers

from .models import Notification


class NotificationReadSerializer(serializers.ModelSerializer):
    createdAt = serializers.DateTimeField(source="created_at", read_only=True)
    isRead = serializers.BooleanField(source="is_read", read_only=True)

    class Meta:
        model = Notification
        fields = [
            "id",
            "title",
            "body",
            "category",
            "type",
            "data",
            "isRead",
            "createdAt",
        ]


class NotificationUpdateSerializer(serializers.ModelSerializer):
    # seul champ modifiable
    isRead = serializers.BooleanField(source="is_read")

    class Meta:
        model = Notification
        fields = ["isRead"]
