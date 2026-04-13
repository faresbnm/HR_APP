from rest_framework.permissions import BasePermission

class IsRHOrAdmin(BasePermission):
    allowed_roles = {"admin"}  # adjust to your exact role strings

    def has_permission(self, request, view):
        user = request.user
        if not user or not user.is_authenticated:
            return False

        # allow if staff OR role in allowed roles
        return getattr(user, "role", None) in self.allowed_roles

class IsManager(BasePermission):
    def has_permission(self, request, view):
        return bool(request.user and request.user.is_authenticated and request.user.role == "manager")

class IsEmployee(BasePermission):
    def has_permission(self, request, view):
        return bool(request.user and request.user.is_authenticated and request.user.role == "employee")

class IsCandidate(BasePermission):
    def has_permission(self, request, view):
        return bool(request.user and request.user.is_authenticated and request.user.role == "candidate")


class IsSelfOrAdmin(BasePermission):
    def has_object_permission(self, request, view, obj):
        user = request.user
        if not user or not user.is_authenticated:
            return False

        # admin peut tout faire
        if getattr(user, "role", None) == "admin":
            return True

        # sinon: uniquement son propre user
        return obj.id == user.id

