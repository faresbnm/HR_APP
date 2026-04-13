from django.contrib.auth.models import AbstractBaseUser, BaseUserManager, PermissionsMixin
from django.db import models
import uuid

from organization.models import Department

def generate_uuid():
    return str(uuid.uuid4())

class UserManager(BaseUserManager):
    def create_user(self, email, password=None, **extra_fields):
        if not email:
            raise ValueError("Email required")

        email = self.normalize_email(email)
        user = self.model(email=email, **extra_fields)

        if password:
            user.set_password(password)
        else:
            user.set_unusable_password()

        user.save()
        return user

    def create_superuser(self, email, password=None, **extra_fields):
        extra_fields.setdefault("is_staff", True)
        extra_fields.setdefault("is_superuser", True)
        return self.create_user(email, password, **extra_fields)
    
    



class User(AbstractBaseUser, PermissionsMixin):
    id = models.CharField(
        max_length=36,
        primary_key=True,
        default=generate_uuid,
        editable=False
    )
    nom = models.CharField(max_length=100)
    prenom = models.CharField(max_length=100)

    email = models.EmailField(unique=True)
    telephone = models.CharField(max_length=20)

    age = models.IntegerField()

    gender = models.CharField(max_length=1)
    situation_familial = models.CharField(max_length=20)

    children = models.BooleanField(default=False)
    nbr_children = models.IntegerField(null=True, blank=True)

    role = models.CharField(max_length=50, default="candidate")

    department = models.ForeignKey(
        Department,
        null=True,
        blank=True,
        on_delete=models.SET_NULL,
        related_name="users",
    )   
    
    jobTitle = models.CharField(max_length=100, null=True, blank=True)

    avatarBytes = models.BinaryField(null=True, blank=True)

    experiences = models.JSONField(default=list)

    is_active = models.BooleanField(default=True)
    is_staff = models.BooleanField(default=False)
    google_sub = models.CharField(max_length=64, null=True, blank=True, unique=True)


    objects = UserManager()

    USERNAME_FIELD = "email"
    REQUIRED_FIELDS = [
        "nom",
        "prenom"]

    def __str__(self):
        return self.email
