from rest_framework import serializers
from django.utils import timezone
from organization.models import Department
from accounts.models import User
from .models import Offer


STATUS_ORDER = [
    Offer.Status.BROUILLON,
    Offer.Status.PUBLIEE,
    Offer.Status.CLOTUREE,
    Offer.Status.ARCHIVEE,
]


def split_competences(csv_text: str):
    items = []
    for part in (csv_text or "").split(","):
        p = part.strip()
        if p:
            items.append(p)
    return items


def join_competences(value):
    # accepte list[str] ou string "a,b,c"
    if value is None:
        return ""
    if isinstance(value, str):
        return ",".join([x.strip() for x in value.split(",") if x.strip()])
    if isinstance(value, list):
        return ",".join([str(x).strip() for x in value if str(x).strip()])
    return ""


class OfferReadSerializer(serializers.ModelSerializer):
    competences = serializers.SerializerMethodField()
    modeTravail = serializers.CharField(source="mode_travail")
    typeContrat = serializers.CharField(source="type_contrat")
    tempsTravail = serializers.CharField(source="temps_travail")
    salaireMinK = serializers.IntegerField(source="salaire_min_k")
    salaireMaxK = serializers.IntegerField(source="salaire_max_k")
    datePublication = serializers.SerializerMethodField()

    departmentId = serializers.IntegerField(source="department_id")
    department = serializers.CharField(source="department.name")

    recruiterId = serializers.CharField(source="recruiter_id")
    recruiter = serializers.SerializerMethodField()

    # Compteur candidatures (annotate dans OfferViewSet.get_queryset)
    candidaturesCount = serializers.IntegerField(source="candidatures_count", read_only=True)

    class Meta:
        model = Offer
        fields = [
            "id",
            "titre",
            "entreprise",
            "lieu",
            "competences",
            "salaireMinK",
            "salaireMaxK",
            "modeTravail",
            "typeContrat",
            "tempsTravail",
            "statut",
            "description",
            "datePublication",
            "departmentId",
            "department",
            "recruiterId",
            "recruiter",
            "candidaturesCount",
        ]

    def get_competences(self, obj):
        return split_competences(obj.competences_csv)

    def get_recruiter(self, obj):
        # "Nom Prenom"
        nom = getattr(obj.recruiter, "nom", "") or ""
        prenom = getattr(obj.recruiter, "prenom", "") or ""
        full = (nom + " " + prenom).strip()
        return full or obj.recruiter.email

    def get_datePublication(self, obj):
        dt = obj.published_at or obj.created_at
        return dt.isoformat()


class OfferWriteSerializer(serializers.ModelSerializer):
    # compat front actuel: il envoie `competences: List<String>`
    competences = serializers.ListField(child=serializers.CharField(), required=False)
    modeTravail = serializers.ChoiceField(choices=Offer.WorkMode.choices, source="mode_travail", required=False)
    typeContrat = serializers.ChoiceField(choices=Offer.ContractType.choices, source="type_contrat", required=False)
    tempsTravail = serializers.ChoiceField(choices=Offer.WorkTime.choices, source="temps_travail", required=False)
    salaireMinK = serializers.IntegerField(source="salaire_min_k", required=False)
    salaireMaxK = serializers.IntegerField(source="salaire_max_k", required=False)

    # admin choisit
    departmentId = serializers.PrimaryKeyRelatedField(
        source="department",
        queryset=Department.objects.all(),
        required=False,
    )
    recruiterId = serializers.PrimaryKeyRelatedField(
        source="recruiter",
        queryset=User.objects.all(),
        required=False,
    )

    # champ "categorie" supprimé: on l'accepte en entrée pour ne pas casser ton front,
    # mais on l'ignore (write_only).
    categorie = serializers.CharField(required=False, allow_blank=True, write_only=True)

    class Meta:
        model = Offer
        fields = [
            "titre",
            "entreprise",
            "lieu",
            "competences",
            "salaireMinK",
            "salaireMaxK",
            "modeTravail",
            "typeContrat",
            "tempsTravail",
            "statut",
            "description",
            "departmentId",
            "recruiterId",
            "categorie",
        ]

    def validate(self, attrs):
        request = self.context["request"]
        user = request.user
        role = getattr(user, "role", None)

        # manager: doit avoir department
        if role == "manager" and not getattr(user, "department_id", None):
            raise serializers.ValidationError({"department": "Le manager doit avoir un département."})

        # Transition statut: pas de retour arrière
        if "statut" in attrs:
            new_status = attrs["statut"]
            instance = getattr(self, "instance", None)
            if instance:
                old = instance.statut
                if old in STATUS_ORDER and new_status in STATUS_ORDER:
                    if STATUS_ORDER.index(new_status) < STATUS_ORDER.index(old):
                        raise serializers.ValidationError({"statut": "Transition de statut invalide (retour arrière interdit)."})

        return attrs

    def create(self, validated_data):
        request = self.context["request"]
        user = request.user
        role = getattr(user, "role", None)

        competences = validated_data.pop("competences", None)
        validated_data["competences_csv"] = join_competences(competences)

        # Auto-fill manager
        if role == "manager":
            validated_data["department"] = user.department
            validated_data["recruiter"] = user
        else:
            # admin: department + recruiter doivent être fournis
            if "department" not in validated_data:
                raise serializers.ValidationError({"departmentId": "departmentId est requis pour admin."})
            if "recruiter" not in validated_data:
                raise serializers.ValidationError({"recruiterId": "recruiterId est requis pour admin."})

        validated_data["created_by"] = user

        offer = super().create(validated_data)

        if offer.statut == Offer.Status.PUBLIEE and offer.published_at is None:
            offer.published_at = timezone.now()
            offer.save(update_fields=["published_at"])

        return offer

    def update(self, instance, validated_data):
        request = self.context["request"]
        user = request.user
        role = getattr(user, "role", None)

        competences = validated_data.pop("competences", None)
        if competences is not None:
            instance.competences_csv = join_competences(competences)

        # manager: empêche changement department/recruiter
        if role == "manager":
            validated_data.pop("department", None)
            validated_data.pop("recruiter", None)
            instance.department = user.department
            instance.recruiter = user

        offer = super().update(instance, validated_data)

        if offer.statut == Offer.Status.PUBLIEE and offer.published_at is None:
            offer.published_at = timezone.now()
            offer.save(update_fields=["published_at"])

        return offer