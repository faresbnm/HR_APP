from rest_framework import serializers
from .models import User
import re
from django.contrib.auth.password_validation import validate_password




NAME_RE = re.compile(r"^[A-Za-zÀ-ÖØ-öø-ÿ\s'\-]+$")  # letters (incl accents), spaces, ' and -

PHONE_RE = re.compile(r"^\+?\d{8,15}$") 

class RegisterSerializer(serializers.ModelSerializer):
    password = serializers.CharField(write_only=True, min_length=8)
    

    class Meta:
        model = User
        fields = [
            "email", "password", "nom", "prenom", "telephone", "age",
            "gender", "situation_familial", "children", "nbr_children",
            "department", "jobTitle", "experiences", "is_active"
        ]

    def validate_nom(self, value: str) -> str:
        value = (value or "").strip()
        if not value:
            raise serializers.ValidationError({
                "message": "Name is required."
            })
        if not NAME_RE.match(value):
            raise serializers.ValidationError({"message": "Name must contain only letters, spaces, hyphen, or apostrophe."})
        if len(value) < 2:
            raise serializers.ValidationError({"message":"Name is too short."})
        return value

    def validate_prenom(self, value: str) -> str:
        value = (value or "").strip()
        if not value:
            raise serializers.ValidationError({"message":"Firstname is required."})
        if not NAME_RE.match(value):
            raise serializers.ValidationError({"message":"Firstname must contain only letters, spaces, hyphen, or apostrophe."})
        if len(value) < 2:
            raise serializers.ValidationError({"message":"Firstname is too short."})
        return value

    def validate_age(self, value) -> int:
        # If your model field is IntegerField, DRF already rejects letters.
        # This still enforces logical bounds.
        if value is None:
            raise serializers.ValidationError({"message":"Age is required."})
        if not isinstance(value, int):
            raise serializers.ValidationError({"message":"Age must be an integer."})
        if value < 0:
            raise serializers.ValidationError({"message":"Age cannot be negative."})
        if value > 120:
            raise serializers.ValidationError({"message":"Age looks unrealistic (max 120)."})
        return value

    def validate_telephone(self, value: str) -> str:
        value = (value or "").strip().replace(" ", "")
        if value and not PHONE_RE.match(value):
            raise serializers.ValidationError({"message":"Telephone must be digits (8–15) and may start with '+'."})
        return value

    def validate(self, attrs):
        children = attrs.get("children")
        nbr = attrs.get("nbr_children")
        gender = attrs.get("gender")

        # If children is False, nbr_children must be 0 or None
        if children is False and nbr not in (None, 0):
            raise serializers.ValidationError({
                "message": "Must be 0 or null when children is False."
            })

        # If children is True, nbr_children must be >= 1 (optional rule)
        if children is True and (nbr is None or nbr < 1):
            raise serializers.ValidationError({
                "message": "Must be at least 1 when children is True."
            })
        
        if nbr < 0:
            raise serializers.ValidationError({
                "message": "Must be at least 1 when children is True."
            })

        return attrs

    def create(self, validated_data):
        password = validated_data.pop("password")
        return User.objects.create_user(password=password, **validated_data)
    

class GoogleCompleteSerializer(RegisterSerializer):
    # password is optional for Google accounts
    password = serializers.CharField(write_only=True, min_length=8, required=False, allow_blank=True)

    def validate_password(self, value):
        if not value:
            return value
        validate_password(value)
        return value

    def create(self, validated_data):
        password = validated_data.pop("password", None)
        user = User.objects.create_user(password=None, **validated_data)

        if password:
            user.set_password(password)
            user.save(update_fields=["password"])

        return user

class UserReadSerializer(serializers.ModelSerializer):
    department_name = serializers.CharField(source="department.name", read_only=True)

    class Meta:
        model = User
        fields = [
            "id", "email", "nom", "prenom", "telephone", "age", "gender",
            "situation_familial", "children", "nbr_children",
            "role", "department", "department_name",
            "jobTitle", "experiences", "is_active",
        ]



class UserUpdateSerializer(serializers.ModelSerializer):
    class Meta:
        model = User
        fields = [
            "email", "nom", "prenom", "telephone", "age",
            "gender", "situation_familial", "children", "nbr_children",
            "role", "department", "jobTitle", "experiences", "is_active"
        ]

    def validate(self, attrs):
        request = self.context.get("request")
        is_admin = bool(request and getattr(request.user, "role", None) == "admin")

        # champs que seuls les admins peuvent changer
        protected = {"role", "department", "is_active"}

        if not is_admin:
            for f in protected:
                if f in attrs:
                    raise serializers.ValidationError({f: "Vous n'avez pas le droit de modifier ce champ."})

        # garde ta validation actuelle enfants / nbr_children
        children = attrs.get("children")
        nbr = attrs.get("nbr_children")
        if nbr is not None and nbr < 0:
            raise serializers.ValidationError({"nbr_children": "Cannot be negative."})
        if children is False and nbr not in (None, 0):
            raise serializers.ValidationError({"nbr_children": "Must be 0 or null when children is False."})
        if children is True and (nbr is None or nbr < 1):
            raise serializers.ValidationError({"nbr_children": "Must be at least 1 when children is True."})

        return attrs


class PasswordResetRequestSerializer(serializers.Serializer):
    email = serializers.EmailField()


class PasswordResetConfirmSerializer(serializers.Serializer):
    email = serializers.EmailField()
    token = serializers.CharField()
    new_password = serializers.CharField(write_only=True, min_length=8)

    def validate_new_password(self, value: str) -> str:
        validate_password(value)
        return value

class PasswordChangeSerializer(serializers.Serializer):
    old_password = serializers.CharField(write_only=True, required=False, allow_blank=True)
    new_password = serializers.CharField(write_only=True, min_length=8)

    def validate(self, attrs):
        request = self.context.get("request")
        user = getattr(request, "user", None)

        # Si l’utilisateur a déjà un mot de passe, on exige l’ancien
        if user and user.has_usable_password():
            old = (attrs.get("old_password") or "").strip()
            if not old:
                raise serializers.ValidationError({"old_password": "Old password is required."})
            if not user.check_password(old):
                raise serializers.ValidationError({"old_password": "Old password is incorrect."})

        # Valide le nouveau mot de passe avec les validators Django
        validate_password(attrs["new_password"], user=user)
        return attrs