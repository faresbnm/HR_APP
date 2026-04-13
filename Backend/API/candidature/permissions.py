from rest_framework.permissions import BasePermission


class CandidatureAccessPolicy(BasePermission):
    """
    - Candidat: CRUD sur ses candidatures (create/list/retrieve/delete)
    - Manager/Admin: list/retrieve (et plus tard gestion)
    """

    def has_permission(self, request, view):
        u = request.user
        if not u or not u.is_authenticated:
            return False

        role = getattr(u, "role", None)

        # ✅ Seuls admin/manager/candidate ont accès à ces endpoints
        if role in ("admin", "manager", "candidate", "employee"):
            return True

        return False
