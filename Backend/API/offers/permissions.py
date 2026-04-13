from rest_framework.permissions import BasePermission, SAFE_METHODS


class IsAdminOrManager(BasePermission):
    def has_permission(self, request, view):
        u = request.user
        return bool(u and u.is_authenticated and getattr(u, "role", None) in ("admin", "manager"))


class OfferAccessPolicy(BasePermission):
    """
    - Lecture (GET/HEAD/OPTIONS):
        - admin/manager: ok
        - autres: ok mais seulement PUBLIEE (filtré dans queryset)
    - Écriture (POST/PATCH/PUT/DELETE):
        - admin/manager seulement
    - Objet:
        - manager: seulement sur son département
        - admin: tout
    """

    def has_permission(self, request, view):
        u = request.user
        if not u or not u.is_authenticated:
            return False

        if request.method in SAFE_METHODS:
            return True

        return getattr(u, "role", None) in ("admin", "manager")

    def has_object_permission(self, request, view, obj):
        u = request.user
        if not u or not u.is_authenticated:
            return False

        role = getattr(u, "role", None)

        if role == "admin":
            return True

        if role == "manager":
            # manager limité à son département
            return obj.department_id == getattr(u, "department_id", None)

        # autres rôles: lecture filtrée dans queryset (PUBLIEE)
        return request.method in SAFE_METHODS