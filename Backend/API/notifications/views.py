from rest_framework import mixins, status, viewsets
from rest_framework.decorators import action
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response

from .models import Notification
from .serializers import NotificationReadSerializer, NotificationUpdateSerializer


class NotificationViewSet(
    mixins.ListModelMixin,
    mixins.RetrieveModelMixin,
    mixins.UpdateModelMixin,
    viewsets.GenericViewSet,
):
    permission_classes = [IsAuthenticated]
    queryset = Notification.objects.select_related("recipient").all()

    def get_queryset(self):
        qs = super().get_queryset().filter(recipient=self.request.user)
        unread = self.request.query_params.get("unread")
        if unread in ("1", "true", "True"):
            qs = qs.filter(is_read=False)
        return qs

    def get_serializer_class(self):
        if self.action in ("update", "partial_update"):
            return NotificationUpdateSerializer
        return NotificationReadSerializer

    def partial_update(self, request, *args, **kwargs):
        # force sécurité: l'utilisateur ne peut que marquer lu/non-lu
        return super().partial_update(request, *args, **kwargs)

    @action(detail=False, methods=["get"])
    def unread_count(self, request):
        c = Notification.objects.filter(recipient=request.user, is_read=False).count()
        return Response({"count": c})

    @action(detail=False, methods=["post"])
    def mark_all_read(self, request):
        Notification.objects.filter(recipient=request.user, is_read=False).update(is_read=True)
        return Response({"ok": True}, status=status.HTTP_200_OK)
