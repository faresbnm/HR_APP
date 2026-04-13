from rest_framework import serializers
from offers.models import Offer
from documents.models import Document
from documents.serializers import DocumentCreateSerializer, DocumentReadSerializer
from .models import Candidature


class OfferMiniSerializer(serializers.ModelSerializer):
    modeTravail = serializers.CharField(source="mode_travail", read_only=True)
    typeContrat = serializers.CharField(source="type_contrat", read_only=True)
    tempsTravail = serializers.CharField(source="temps_travail", read_only=True)
    salaireMinK = serializers.IntegerField(source="salaire_min_k", read_only=True)
    salaireMaxK = serializers.IntegerField(source="salaire_max_k", read_only=True)
    datePublication = serializers.SerializerMethodField()

    # IMPORTANT: nécessaire pour les filtres Pipeline (admin/manager)
    departmentId = serializers.IntegerField(source="department_id", read_only=True)
    department = serializers.CharField(source="department.name", read_only=True)

    recruiterId = serializers.UUIDField(source="recruiter_id", allow_null=True, read_only=True)
    recruiter = serializers.SerializerMethodField()

    class Meta:
        model = Offer
        fields = [
            "id",
            "titre",
            "entreprise",
            "lieu",
            "modeTravail",
            "typeContrat",
            "tempsTravail",
            "salaireMinK",
            "salaireMaxK",
            "statut",
            "datePublication",
            "departmentId",
            "department",
            "recruiterId",
            "recruiter",
        ]

    def get_datePublication(self, obj):
        dt = obj.published_at or obj.created_at
        return dt.isoformat()

    def get_recruiter(self, obj):
        r = getattr(obj, "recruiter", None)
        if not r:
            return ""
        nom = getattr(r, "nom", "") or ""
        prenom = getattr(r, "prenom", "") or ""
        full = (f"{prenom} {nom}").strip()
        return full or getattr(r, "email", "") or ""


def _step_meta(statut: str):
    # 6 étapes (UI)
    mapping = {
        Candidature.Status.ENVOYEE: (1, 6, "Qualification interne"),
        Candidature.Status.QUALIFICATION_INTERNE: (2, 6, "1er entretien"),
        Candidature.Status.FIRST_INTERVIEW: (3, 6, "2e entretien"),
        Candidature.Status.SECOND_INTERVIEW: (4, 6, "Proposition de contrat"),
        Candidature.Status.CONTRACT_PROPOSAL: (5, 6, "Signature du contrat"),
        Candidature.Status.CONTRACT_SIGNED: (6, 6, "-"),
        Candidature.Status.REFUSEE: (6, 6, "-"),
    }
    return mapping.get(statut, (1, 6, "-"))


class CandidatureReadSerializer(serializers.ModelSerializer):
    offerId = serializers.UUIDField(source="offer_id", read_only=True)
    candidatId = serializers.UUIDField(source="candidate_id", read_only=True)

    # Infos candidat (admin/manager + utile côté candidat)
    userFullName = serializers.SerializerMethodField()
    userEmail = serializers.EmailField(source="candidate.email", read_only=True)
    userPhone = serializers.CharField(source="candidate.telephone", read_only=True)

    motivationMessage = serializers.CharField(source="motivation_message", read_only=True)
    quickApply = serializers.BooleanField(source="quick_apply", read_only=True)
    appliedAt = serializers.DateTimeField(source="created_at", read_only=True)

    offer = OfferMiniSerializer(read_only=True)

    cvDocumentId = serializers.UUIDField(source="cv_document_id", allow_null=True, read_only=True)
    cvDocument = DocumentReadSerializer(source="cv_document", allow_null=True, read_only=True)
    cvName = serializers.SerializerMethodField()

    # URL de téléchargement (auth obligatoire)
    cvDownloadUrl = serializers.SerializerMethodField()

    stepCurrent = serializers.SerializerMethodField()
    stepTotal = serializers.SerializerMethodField()
    nextStepLabel = serializers.SerializerMethodField()
    feedbackMessage = serializers.SerializerMethodField()

    class Meta:
        model = Candidature
        fields = [
            "id",
            "offerId",
            "candidatId",
            "userFullName",
            "userEmail",
            "userPhone",
            "statut",
            "motivationMessage",
            "quickApply",
            "appliedAt",
            "offer",
            "cvDocumentId",
            "cvDocument",
            "cvName",
            "cvDownloadUrl",
            "stepCurrent",
            "stepTotal",
            "nextStepLabel",
            "feedbackMessage",
        ]

    def get_userFullName(self, obj: Candidature):
        fn = getattr(obj.candidate, "prenom", "") or ""
        ln = getattr(obj.candidate, "nom", "") or ""
        return (f"{fn} {ln}").strip()

    def get_cvName(self, obj: Candidature):
        if obj.cv_document_id:
            return obj.cv_document.original_name
        if obj.cv_file:
            return obj.cv_file.name.split("/")[-1]
        return ""

    def get_cvDownloadUrl(self, obj: Candidature):
        # Document du profil
        if obj.cv_document_id:
            return f"/documents/{obj.cv_document_id}/download/"

        # CV uploadé directement dans la candidature
        if obj.cv_file:
            return f"/api/candidatures/{obj.id}/cv/"

        return ""

    def get_stepCurrent(self, obj):
        return _step_meta(obj.statut)[0]

    def get_stepTotal(self, obj):
        return _step_meta(obj.statut)[1]

    def get_nextStepLabel(self, obj):
        return _step_meta(obj.statut)[2]

    def get_feedbackMessage(self, obj):
        # plus tard: feedback RH
        return ""


class CandidatureCreateSerializer(serializers.Serializer):
    offerId = serializers.UUIDField()
    motivationMessage = serializers.CharField(required=False, allow_blank=True, default="")
    quickApply = serializers.BooleanField(required=False, default=True)

    # soit document du profil, soit upload
    cvDocumentId = serializers.UUIDField(required=False, allow_null=True)
    cvFile = serializers.FileField(required=False)
    saveToProfile = serializers.BooleanField(required=False, default=False)

    def validate(self, attrs):
        request = self.context["request"]
        user = request.user

        # uniquement candidat (tu peux élargir si besoin)
        if getattr(user, "role", None) != "candidate":
            raise serializers.ValidationError({"detail": "Seul un candidat peut déposer une candidature."})

        # offre existe
        try:
            offer = Offer.objects.get(pk=attrs["offerId"])
        except Offer.DoesNotExist:
            raise serializers.ValidationError({"offerId": "Offre introuvable."})

        # candidat ne voit/choisit que publiée
        if offer.statut != Offer.Status.PUBLIEE:
            raise serializers.ValidationError({"offerId": "Offre non publiée."})

        # unique
        if Candidature.objects.filter(offer=offer, candidate=user).exists():
            raise serializers.ValidationError({"detail": "Vous avez déjà postulé à cette offre."})

        # cv
        cv_doc_id = attrs.get("cvDocumentId")
        cv_file = attrs.get("cvFile")

        if cv_doc_id:
            if not Document.objects.filter(pk=cv_doc_id, owner=user).exists():
                raise serializers.ValidationError({"cvDocumentId": "Document introuvable (ou pas à vous)."})
        elif not cv_file:
            # fallback: dernier document du profil
            last_doc = Document.objects.filter(owner=user).order_by("-updated_at").first()
            if not last_doc:
                raise serializers.ValidationError({"cvFile": "CV requis (aucun document dans votre profil)."})
            attrs["cvDocumentId"] = last_doc.id

        attrs["_offer"] = offer
        return attrs

    def create(self, validated_data):
        request = self.context["request"]
        user = request.user
        offer = validated_data["_offer"]

        cv_doc = None
        cv_file = None

        cv_doc_id = validated_data.get("cvDocumentId")
        up = validated_data.get("cvFile")
        save_to_profile = validated_data.get("saveToProfile", False)

        if up:
            if save_to_profile:
                # crée un Document dans le profil
                doc_ser = DocumentCreateSerializer(
                    data={"kind": "cv", "file": up},
                    context={"request": request},
                )
                doc_ser.is_valid(raise_exception=True)
                cv_doc = doc_ser.save()
            else:
                cv_file = up
        else:
            # document existant
            cv_doc = Document.objects.get(pk=cv_doc_id, owner=user)

        c = Candidature.objects.create(
            offer=offer,
            candidate=user,
            motivation_message=validated_data.get("motivationMessage", ""),
            quick_apply=validated_data.get("quickApply", True),
            cv_document=cv_doc,
            cv_file=cv_file,
            statut=Candidature.Status.ENVOYEE,
        )
        return c
