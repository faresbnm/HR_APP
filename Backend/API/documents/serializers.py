from rest_framework import serializers
from accounts.models import User
from .models import Document


class DocumentReadSerializer(serializers.ModelSerializer):
    owner = serializers.CharField(source="owner.id", read_only=True)
    ownerName = serializers.SerializerMethodField()
    name = serializers.CharField(source="original_name", read_only=True)
    updatedAt = serializers.DateTimeField(source="updated_at", read_only=True)
    url = serializers.SerializerMethodField()
    demandeId = serializers.UUIDField(source="demande_id", allow_null=True, read_only=True)

    class Meta:
        model = Document
        fields = [
            "id",
            "owner",
            "ownerName",
            "kind",
            "name",
            "mime_type",
            "size",
            "updatedAt",
            "url",
            "demandeId",
        ]

    def get_url(self, obj):
        return f"/documents/{obj.id}/download/"

    def get_ownerName(self, obj):
        full = f"{getattr(obj.owner, 'prenom', '')} {getattr(obj.owner, 'nom', '')}".strip()
        if full:
            return full
        return getattr(obj.owner, "email", "")


class DocumentCreateSerializer(serializers.ModelSerializer):
    file = serializers.FileField(write_only=True)
    kind = serializers.ChoiceField(choices=Document.Kind.choices)
    demandeId = serializers.UUIDField(required=False, allow_null=True)
    ownerId = serializers.UUIDField(required=False, allow_null=True, write_only=True)

    class Meta:
        model = Document
        fields = ["kind", "file", "demandeId", "ownerId"]

    def validate(self, attrs):
        request = self.context["request"]
        requester = request.user
        role = getattr(requester, "role", None)
        kind = attrs.get("kind")
        demande_id = attrs.get("demandeId")
        owner_id = attrs.get("ownerId")
        if kind == Document.Kind.DEMANDE_ATTACHMENT and demande_id is None:
            raise serializers.ValidationError({"demandeId": "demandeId is required for demande_attachment."})
        if kind == Document.Kind.DEMANDE_ATTACHMENT and demande_id is not None:
            from employee.models import Demande

            if not Demande.objects.filter(pk=demande_id, requester=requester).exists():
                raise serializers.ValidationError(
                    {"demandeId": "Demande introuvable (ou pas a vous)."}
                )
        if owner_id is not None and role not in ("admin", "manager"):
            raise serializers.ValidationError({"ownerId": "Seuls admin/manager peuvent definir ownerId."})
        if kind in (Document.Kind.PAYSLIP, Document.Kind.SHARED_DOCUMENT):
            if role not in ("admin", "manager"):
                raise serializers.ValidationError(
                    {"kind": "Seuls admin/manager peuvent uploader ce type de document."}
                )
            if owner_id is None:
                raise serializers.ValidationError(
                    {"ownerId": "ownerId est obligatoire pour bulletin de paie/document partage."}
                )
        if owner_id is not None and not User.objects.filter(pk=owner_id).exists():
            raise serializers.ValidationError({"ownerId": "Utilisateur cible introuvable."})
        return attrs

    def create(self, validated_data):
        request = self.context["request"]
        f = validated_data["file"]
        owner_id = validated_data.get("ownerId")
        owner = request.user
        if owner_id is not None and getattr(request.user, "role", None) in ("admin", "manager"):
            owner = User.objects.get(pk=owner_id)

        doc = Document(
            owner=owner,
            kind=validated_data["kind"],
            demande_id=validated_data.get("demandeId"),
            file=f,
            original_name=getattr(f, "name", "document"),
            mime_type=getattr(f, "content_type", "") or "",
            size=getattr(f, "size", 0) or 0,
        )
        doc.save()
        return doc
