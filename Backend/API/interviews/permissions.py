from rest_framework.permissions import BasePermission


class InterviewAccessPolicy(BasePermission):
    """
    - admin/manager: full access
    - candidate: read only on own interviews
    """

    def has_permission(self, request, view):
        u = request.user
        if not u or not u.is_authenticated:
            return False

        role = getattr(u, "role", None)
        if role in ("admin", "manager"):
            return True
        if role in ("candidate", "employee") and request.method in ("GET", "HEAD", "OPTIONS"):
            return True

        return False
