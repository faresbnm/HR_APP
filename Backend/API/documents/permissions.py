from rest_framework.permissions import BasePermission

class IsOwnerOrManagerAdmin(BasePermission):
    """
    - admin/manager : accès à tout
    - autres rôles : accès seulement à leurs documents
    """
    def has_object_permission(self, request, view, obj):
        user = request.user
        if not user or not user.is_authenticated:
            return False

        role = getattr(user, "role", None)
        if role in ("admin", "manager"):
            return True

        return obj.owner_id == user.id