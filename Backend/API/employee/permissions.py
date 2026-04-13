from rest_framework.permissions import BasePermission, SAFE_METHODS


class DemandeAccessPolicy(BasePermission):
    def has_permission(self, request, view):
        u = request.user
        if not u or not u.is_authenticated:
            return False
        return getattr(u, "role", None) in ("admin", "manager", "employee", "candidate")

    def has_object_permission(self, request, view, obj):
        role = getattr(request.user, "role", None)
        if role == "admin":
            return True
        if role == "manager":
            return True
        return str(obj.requester_id) == str(request.user.id)


class IntegrationAccessPolicy(BasePermission):
    def has_permission(self, request, view):
        u = request.user
        if not u or not u.is_authenticated:
            return False
        return getattr(u, "role", None) in ("admin", "manager", "employee")

    def has_object_permission(self, request, view, obj):
        role = getattr(request.user, "role", None)
        if role == "admin":
            return True
        if role == "manager":
            return True
        return str(obj.employee_id) == str(request.user.id)


class OnboardingConfigAccessPolicy(BasePermission):
    def has_permission(self, request, view):
        u = request.user
        if not u or not u.is_authenticated:
            return False
        role = getattr(u, "role", None)
        if request.method in SAFE_METHODS:
            return role in ("admin", "manager", "employee")
        return role in ("admin", "manager")


class InterviewFeedbackAccessPolicy(BasePermission):
    def has_permission(self, request, view):
        u = request.user
        if not u or not u.is_authenticated:
            return False
        return getattr(u, "role", None) in ("admin", "manager", "employee", "candidate")

    def has_object_permission(self, request, view, obj):
        role = getattr(request.user, "role", None)
        if role == "admin":
            return True
        if role == "manager":
            return True
        return str(obj.author_id) == str(request.user.id)

