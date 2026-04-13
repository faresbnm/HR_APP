from django.contrib.auth import get_user_model
from rest_framework import serializers

from candidature.models import Candidature

from .models import Interview

User = get_user_model()


class InterviewReadSerializer(serializers.ModelSerializer):
    candidatureId = serializers.UUIDField(source="candidature_id", read_only=True)
    candidateId = serializers.CharField(source="candidate_id", read_only=True)
    lienOuLieu = serializers.CharField(source="lien_ou_lieu", read_only=True)
    interviewerIds = serializers.SerializerMethodField()
    messageInvitation = serializers.CharField(source="message_invitation", read_only=True)
    creneauxProposes = serializers.JSONField(source="creneaux_proposes", read_only=True)
    notesInterviewer = serializers.CharField(source="notes_interviewer", read_only=True, allow_null=True)
    motifAnnulation = serializers.CharField(source="motif_annulation", read_only=True, allow_null=True)
    scoreSoft = serializers.FloatField(source="score_soft", read_only=True, allow_null=True)
    scoreTech = serializers.FloatField(source="score_tech", read_only=True, allow_null=True)
    scoreCulture = serializers.FloatField(source="score_culture", read_only=True, allow_null=True)

    class Meta:
        model = Interview
        fields = [
            "id",
            "candidatureId",
            "candidateId",
            "debut",
            "fin",
            "mode",
            "lienOuLieu",
            "statut",
            "interviewerIds",
            "messageInvitation",
            "creneauxProposes",
            "notesInterviewer",
            "motifAnnulation",
            "scoreSoft",
            "scoreTech",
            "scoreCulture",
        ]

    def get_interviewerIds(self, obj: Interview):
        return [str(v) for v in obj.interviewers.values_list("id", flat=True)]


class InterviewWriteSerializer(serializers.ModelSerializer):
    candidatureId = serializers.UUIDField(write_only=True, required=False)
    candidateId = serializers.CharField(write_only=True, required=False)
    lienOuLieu = serializers.CharField(source="lien_ou_lieu", required=False, allow_blank=True)
    interviewerIds = serializers.ListField(
        child=serializers.CharField(),
        write_only=True,
        required=False,
    )
    messageInvitation = serializers.CharField(
        source="message_invitation",
        required=False,
        allow_blank=True,
    )
    creneauxProposes = serializers.JSONField(source="creneaux_proposes", required=False)
    notesInterviewer = serializers.CharField(source="notes_interviewer", required=False, allow_blank=True, allow_null=True)
    motifAnnulation = serializers.CharField(source="motif_annulation", required=False, allow_blank=True, allow_null=True)
    scoreSoft = serializers.FloatField(source="score_soft", required=False, allow_null=True)
    scoreTech = serializers.FloatField(source="score_tech", required=False, allow_null=True)
    scoreCulture = serializers.FloatField(source="score_culture", required=False, allow_null=True)

    class Meta:
        model = Interview
        fields = [
            "candidatureId",
            "candidateId",
            "debut",
            "fin",
            "mode",
            "lienOuLieu",
            "statut",
            "interviewerIds",
            "messageInvitation",
            "creneauxProposes",
            "notesInterviewer",
            "motifAnnulation",
            "scoreSoft",
            "scoreTech",
            "scoreCulture",
        ]

    def validate(self, attrs):
        request = self.context["request"]
        role = getattr(request.user, "role", None)
        if role not in ("admin", "manager"):
            raise serializers.ValidationError({"detail": "Seuls admin/manager peuvent gerer les entretiens."})

        candidature_id = self.initial_data.get("candidatureId")
        candidate_id = self.initial_data.get("candidateId")
        instance = getattr(self, "instance", None)

        if instance is None and not candidature_id:
            raise serializers.ValidationError({"candidatureId": "Ce champ est obligatoire."})

        if candidature_id:
            try:
                candidature = Candidature.objects.select_related("candidate", "offer").get(pk=candidature_id)
            except Candidature.DoesNotExist:
                raise serializers.ValidationError({"candidatureId": "Candidature introuvable."})
        else:
            candidature = instance.candidature

        # manager: seulement les candidatures de son department
        if role == "manager":
            manager_dept_id = getattr(request.user, "department_id", None)
            offer_dept_id = getattr(candidature.offer, "department_id", None)
            if not manager_dept_id or manager_dept_id != offer_dept_id:
                raise serializers.ValidationError({"detail": "Vous ne pouvez pas gerer cet entretien."})

        resolved_candidate_id = candidate_id or str(candidature.candidate_id)
        if str(candidature.candidate_id) != str(resolved_candidate_id):
            raise serializers.ValidationError({"candidateId": "Le candidat doit correspondre a la candidature."})

        # timestamps coherent
        debut = attrs.get("debut", getattr(instance, "debut", None))
        fin = attrs.get("fin", getattr(instance, "fin", None))
        if debut and fin and fin <= debut:
            raise serializers.ValidationError({"fin": "La fin doit etre apres le debut."})

        interviewer_ids = self.initial_data.get("interviewerIds", None)
        interviewers = None
        if interviewer_ids is not None:
            if not isinstance(interviewer_ids, list):
                raise serializers.ValidationError({"interviewerIds": "Format invalide."})
            interviewers = list(
                User.objects.filter(id__in=interviewer_ids, is_active=True).only("id")
            )
            found = {str(u.id) for u in interviewers}
            missing = [str(i) for i in interviewer_ids if str(i) not in found]
            if missing:
                raise serializers.ValidationError({"interviewerIds": f"Utilisateurs introuvables: {', '.join(missing)}"})

        attrs["_candidature"] = candidature
        attrs["_candidate"] = candidature.candidate
        attrs["_interviewers"] = interviewers
        return attrs

    def create(self, validated_data):
        # remove transport-only camelCase inputs from validated_data
        validated_data.pop("candidatureId", None)
        validated_data.pop("candidateId", None)
        validated_data.pop("interviewerIds", None)

        candidature = validated_data.pop("_candidature")
        candidate = validated_data.pop("_candidate")
        interviewers = validated_data.pop("_interviewers", None)

        interview = Interview.objects.create(
            candidature=candidature,
            candidate=candidate,
            created_by=self.context["request"].user,
            **validated_data,
        )
        if interviewers is not None:
            interview.interviewers.set(interviewers)
        return interview

    def update(self, instance, validated_data):
        # remove transport-only camelCase inputs from validated_data
        validated_data.pop("candidatureId", None)
        validated_data.pop("candidateId", None)
        validated_data.pop("interviewerIds", None)

        validated_data.pop("_candidature", None)
        validated_data.pop("_candidate", None)
        interviewers = validated_data.pop("_interviewers", None)

        for k, v in validated_data.items():
            setattr(instance, k, v)
        instance.save()

        if interviewers is not None:
            instance.interviewers.set(interviewers)

        return instance
