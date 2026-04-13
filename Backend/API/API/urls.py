from django.contrib import admin
from django.urls import include, path
from rest_framework_simplejwt.views import TokenObtainPairView, TokenRefreshView
from accounts.views import (
    RegisterView,
    LogoutView,
    UserListView,
    UserDetailView,
    GoogleStartView,
    GoogleCompleteView,
    MeView,
    PasswordResetRequestView,
    PasswordResetConfirmView,
    PasswordChangeView,
)
from organization.views import DepartmentListView
from documents.views import DocumentListCreateView, DocumentDeleteView, DocumentDownloadView
from django.conf import settings
from django.conf.urls.static import static
from rest_framework.routers import DefaultRouter
from offers.views import OfferViewSet
from candidature.views import CandidatureViewSet  
from notifications.views import NotificationViewSet
from interviews.views import InterviewViewSet
from employee.views import (
    DemandeViewSet,
    EmployeeIntegrationViewSet,
    InterviewFeedbackViewSet,
    OnboardingConfigViewSet,
)

router = DefaultRouter()
router.register(r"api/offers", OfferViewSet, basename="offers")
router.register(r"api/candidatures", CandidatureViewSet, basename="candidatures")  # NEW
router.register(r"api/notifications", NotificationViewSet, basename="notifications")
router.register(r"api/interviews", InterviewViewSet, basename="interviews")
router.register(r"api/demandes", DemandeViewSet, basename="demandes")
router.register(r"api/integrations", EmployeeIntegrationViewSet, basename="integrations")
router.register(r"api/interview-feedbacks", InterviewFeedbackViewSet, basename="interview-feedbacks")
router.register(r"api/onboarding-config", OnboardingConfigViewSet, basename="onboarding-config")

urlpatterns = [
    path("admin/", admin.site.urls),
    path("register/", RegisterView.as_view(), name="register"),
    path("token/", TokenObtainPairView.as_view(), name="token_obtain_pair"),
    path("token/refresh/", TokenRefreshView.as_view(), name="token_refresh"),
    path("logout/", LogoutView.as_view(), name="logout_view"),
    path("users/", UserListView.as_view(), name="users-list"),
    path("users/<str:pk>/", UserDetailView.as_view(), name="users-detail"),
    path("auth/google/start/", GoogleStartView.as_view(), name="google-start"),
    path("auth/google/complete/", GoogleCompleteView.as_view(), name="google-complete"),
    path("me/", MeView.as_view(), name="me"),
    path("password/reset/", PasswordResetRequestView.as_view(), name="password-reset"),
    path("password/reset/confirm/", PasswordResetConfirmView.as_view(), name="password-reset-confirm"),
    path("password/change/", PasswordChangeView.as_view(), name="password-change"),
    path("api/departments/", DepartmentListView.as_view(), name="departments-list"),
    path("documents/", DocumentListCreateView.as_view(), name="documents-list-create"),
    path("documents/<uuid:pk>/", DocumentDeleteView.as_view(), name="documents-delete"),
    path("documents/<uuid:pk>/download/", DocumentDownloadView.as_view(), name="documents-download"),
    path("", include(router.urls)),
]

if settings.DEBUG:
    urlpatterns += static(settings.MEDIA_URL, document_root=settings.MEDIA_ROOT)
