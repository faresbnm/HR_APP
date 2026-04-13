from rest_framework.views import APIView
from rest_framework import generics
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response
from rest_framework import status
from rest_framework_simplejwt.tokens import RefreshToken
from .serializers import (
    RegisterSerializer,
    UserReadSerializer,
    UserUpdateSerializer,
    GoogleCompleteSerializer,
    PasswordResetRequestSerializer,
    PasswordResetConfirmSerializer,
    PasswordChangeSerializer,
)
from .permissions import IsRHOrAdmin, IsSelfOrAdmin
from .models import User
from rest_framework_simplejwt.exceptions import TokenError
from google.oauth2 import id_token
from google.auth.transport import requests as google_requests
from django.conf import settings
from rest_framework_simplejwt.tokens import AccessToken
from datetime import timedelta
import json
import urllib.request
import urllib.error
import urllib.parse

from django.contrib.auth.tokens import default_token_generator
from django.core.mail import send_mail




class GoogleSignupToken(AccessToken):
    lifetime = timedelta(minutes=10)

class GoogleStartView(APIView):
    permission_classes = [AllowAny]

    def post(self, request):
        google_id_token = request.data.get("id_token")
        google_access_token = request.data.get("access_token")

        if not google_id_token and not google_access_token:
            return Response(
                {"message": "id_token or access_token is required"},
                status=status.HTTP_400_BAD_REQUEST
            )

        if not getattr(settings, "GOOGLE_CLIENT_ID", ""):
            return Response({"message": "GOOGLE_CLIENT_ID not configured"}, status=status.HTTP_500_INTERNAL_SERVER_ERROR)

        payload = None

        # 1) Preferred: id_token (Android/iOS usually)
        if google_id_token:
            try:
                payload = id_token.verify_oauth2_token(
                    google_id_token,
                    google_requests.Request(),
                    settings.GOOGLE_CLIENT_ID,
                )
            except Exception:
                return Response({"message": "Invalid Google id_token"}, status=status.HTTP_400_BAD_REQUEST)

        # 2) Web fallback: access_token -> userinfo
        else:
            try:
                req = urllib.request.Request(
                    "https://openidconnect.googleapis.com/v1/userinfo",
                    headers={"Authorization": f"Bearer {google_access_token}"},
                )
                with urllib.request.urlopen(req) as resp:
                    payload = json.load(resp)
            except urllib.error.HTTPError:
                return Response({"message": "Invalid Google access_token"}, status=status.HTTP_400_BAD_REQUEST)
            except Exception:
                return Response({"message": "Failed to verify Google access_token"}, status=status.HTTP_400_BAD_REQUEST)

        email = payload.get("email")
        sub = payload.get("sub")
        if not email or not sub:
            return Response({"message": "Google token missing email/sub"}, status=status.HTTP_400_BAD_REQUEST)

        # ---- le reste de ton code actuel ne change pas ----
        user = User.objects.filter(email=email).first()
        if user:
            if user.google_sub and user.google_sub != sub:
                return Response({"message": "This email is already used by another Google account."},
                                status=status.HTTP_409_CONFLICT)

            if not user.google_sub:
                user.google_sub = sub
                user.save(update_fields=["google_sub"])

            refresh = RefreshToken.for_user(user)
            return Response({
                "status": "LOGIN",
                "user": {"id": user.id, "email": user.email},
                "refresh": str(refresh),
                "access": str(refresh.access_token),
            }, status=status.HTTP_200_OK)

        signup = GoogleSignupToken()
        signup["type"] = "google_signup"
        signup["email"] = email
        signup["google_sub"] = sub

        return Response({
            "status": "SIGNUP_REQUIRED",
            "email": email,
            "signup_token": str(signup),
        }, status=status.HTTP_200_OK)



class GoogleCompleteView(APIView):
    permission_classes = [AllowAny]

    def post(self, request):
        signup_token = request.data.get("signup_token")
        if not signup_token:
            return Response({"message": "signup_token is required"}, status=status.HTTP_400_BAD_REQUEST)

        try:
            token = GoogleSignupToken(signup_token)
        except Exception:
            return Response({"message": "Invalid or expired signup_token"}, status=status.HTTP_400_BAD_REQUEST)

        if token.get("type") != "google_signup":
            return Response({"message": "Wrong token type"}, status=status.HTTP_400_BAD_REQUEST)

        email = token.get("email")
        sub = token.get("google_sub")
        if not email or not sub:
            return Response({"message": "Invalid token payload"}, status=status.HTTP_400_BAD_REQUEST)

        # Prevent race: email created between start and complete
        if User.objects.filter(email=email).exists():
            return Response({"message": "Email already exists"}, status=status.HTTP_409_CONFLICT)

        data = request.data.copy()
        data["email"] = email  # force email from token

        serializer = GoogleCompleteSerializer(data=data)
        serializer.is_valid(raise_exception=True)

        user = serializer.save()
        user.google_sub = sub
        user.save(update_fields=["google_sub"])

        refresh = RefreshToken.for_user(user)
        return Response({
            "status": "CREATED",
            "user": {"id": user.id, "email": user.email},
            "refresh": str(refresh),
            "access": str(refresh.access_token),
        }, status=status.HTTP_201_CREATED)


class MeView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        return Response(UserReadSerializer(request.user).data)
    
    
class RegisterView(APIView):
    permission_classes = [AllowAny]

    def post(self, request):
        serializer = RegisterSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        user = serializer.save()

        refresh = RefreshToken.for_user(user)

        return Response({
            "user": {
                "id": user.id,
                "email": user.email,
            },
            "refresh": str(refresh),
            "access": str(refresh.access_token),
        }, status=status.HTTP_201_CREATED)


class LogoutView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        refresh_token = request.data.get("refresh")
        if not refresh_token:
            return Response({"message": "refresh token is required"}, status=status.HTTP_400_BAD_REQUEST)

        # If client mistakenly sends "Bearer <token>" in body
        if refresh_token.startswith("Bearer "):
            refresh_token = refresh_token.replace("Bearer ", "", 1).strip()

        try:
            token = RefreshToken(refresh_token)
            token.blacklist()
        except TokenError as e:
            return Response({"message": f"TokenError: {str(e)}"}, status=status.HTTP_400_BAD_REQUEST)

        return Response({"message": "Logged out"}, status=status.HTTP_205_RESET_CONTENT)


class UserListView(generics.ListAPIView):
    permission_classes = [IsAuthenticated, IsRHOrAdmin]
    queryset = User.objects.all().order_by("nom", "prenom")
    serializer_class = UserReadSerializer


class UserDetailView(generics.RetrieveUpdateDestroyAPIView):
    permission_classes = [IsAuthenticated, IsSelfOrAdmin]
    queryset = User.objects.all()

    def get_serializer_class(self):
        if self.request.method in ("PUT", "PATCH"):
            return UserUpdateSerializer
        return UserReadSerializer


class PasswordResetRequestView(APIView):
    """Send a password reset token by email.

    Body: {"email": "user@mail.com"}
    Response is always generic to avoid user enumeration.
    """

    permission_classes = [AllowAny]

    def post(self, request):
        serializer = PasswordResetRequestSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        email = serializer.validated_data["email"].strip().lower()
        user = User.objects.filter(email=email).first()

        if user and user.is_active:
            token = default_token_generator.make_token(user)

            reset_url = None
            frontend_url = getattr(settings, "FRONTEND_PASSWORD_RESET_URL", "")
            if frontend_url:
                q_email = urllib.parse.quote(email)
                q_token = urllib.parse.quote(token)
                reset_url = f"{frontend_url}?email={q_email}&token={q_token}"

            lines = [
                "Bonjour,",
                "",
                "Vous avez demandé la réinitialisation de votre mot de passe.",
                "",
                f"Token: {token}",
            ]
            if reset_url:
                lines += ["", f"Lien: {reset_url}"]

            lines += [
                "",
                "Si vous n'êtes pas à l'origine de cette demande, ignorez ce message.",
            ]

            try:
                send_mail(
                    subject="Réinitialisation du mot de passe",
                    message="\n".join(lines),
                    from_email=getattr(settings, "DEFAULT_FROM_EMAIL", None),
                    recipient_list=[email],
                    fail_silently=False,
                )
            except Exception as e:
                # In dev, it's better to see the error explicitly.
                if getattr(settings, "DEBUG", False):
                    return Response(
                        {"message": "Email backend not configured", "details": str(e)},
                        status=status.HTTP_500_INTERNAL_SERVER_ERROR,
                    )

        return Response(
            {"message": "Si l'email existe, un message de réinitialisation a été envoyé."},
            status=status.HTTP_200_OK,
        )


class PasswordResetConfirmView(APIView):
    """Reset password using email + token.

    Body: {"email": "user@mail.com", "token": "...", "new_password": "..."}
    """

    permission_classes = [AllowAny]

    def post(self, request):
        serializer = PasswordResetConfirmSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        email = serializer.validated_data["email"].strip().lower()
        token = serializer.validated_data["token"].strip()
        new_password = serializer.validated_data["new_password"]

        user = User.objects.filter(email=email).first()
        if not user or not user.is_active:
            return Response(
                {"message": "Email ou token invalide."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        if not default_token_generator.check_token(user, token):
            return Response(
                {"message": "Email ou token invalide."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        user.set_password(new_password)
        user.save(update_fields=["password"])

        return Response({"message": "Mot de passe réinitialisé."}, status=status.HTTP_200_OK)
    
class PasswordChangeView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        serializer = PasswordChangeSerializer(
            data=request.data,
            context={"request": request},
        )
        serializer.is_valid(raise_exception=True)

        request.user.set_password(serializer.validated_data["new_password"])
        request.user.save(update_fields=["password"])

        return Response({"message": "Mot de passe modifié."}, status=status.HTTP_200_OK)
