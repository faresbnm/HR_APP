from rest_framework import viewsets, status
from rest_framework.permissions import IsAuthenticated
from rest_framework.parsers import MultiPartParser, FormParser, JSONParser
from rest_framework.response import Response
from rest_framework.exceptions import PermissionDenied
from rest_framework.decorators import action

from django.http import FileResponse
import mimetypes

from documents.models import Document
from offers.models import Offer
from .models import Candidature
from .serializers import CandidatureReadSerializer, CandidatureCreateSerializer
from .permissions import CandidatureAccessPolicy

from accounts.models import User
from notifications.models import Notification


class CandidatureViewSet(viewsets.ModelViewSet):
    permission_classes = [IsAuthenticated, CandidatureAccessPolicy]
    parser_classes = [MultiPartParser, FormParser, JSONParser]

    queryset = Candidature.objects.select_related("offer", "candidate", "cv_document").all().order_by("-created_at")

    def get_queryset(self):
        qs = super().get_queryset()
        u = self.request.user
        role = getattr(u, "role", None)

        # candidat: uniquement ses candidatures
        if role in ("candidate", "employee"):
            qs = qs.filter(candidate=u)

        # manager: candidatures des offres de son département
        if role == "manager":
            dept_id = getattr(u, "department_id", None)
            qs = qs.filter(offer__department_id=dept_id)

        # filtres optionnels
        offer_id = self.request.query_params.get("offer")
        if offer_id:
            qs = qs.filter(offer_id=offer_id)

        return qs

    def get_serializer_class(self):
        if self.action == "create":
            return CandidatureCreateSerializer
        return CandidatureReadSerializer

    def create(self, request, *args, **kwargs):
        ser = CandidatureCreateSerializer(data=request.data, context={"request": request})
        ser.is_valid(raise_exception=True)
        c = ser.save()

        # ======================================================
        # Notifications (MVP)
        # - Admin: toutes les candidatures
        # - Manager: uniquement les offres créées par ce manager
        # ======================================================
        try:
            _notify_new_application(c)
        except Exception:
            # on ne bloque jamais la création si la notification échoue
            pass

        return Response(CandidatureReadSerializer(c).data, status=status.HTTP_201_CREATED)

    def partial_update(self, request, *args, **kwargs):
        instance = self.get_object()
        old_status = instance.statut

        role = getattr(request.user, "role", None)
        if role in ("candidate", "employee") and "statut" in request.data:
            raise PermissionDenied("Un candidat ne peut pas modifier le statut de sa candidature.")

        response = super().partial_update(request, *args, **kwargs)

        instance.refresh_from_db(fields=["statut"])
        if old_status != instance.statut:
            try:
                _apply_contract_signed_side_effects(instance)
            except Exception:
                pass
            try:
                _notify_status_changed(instance, old_status)
            except Exception:
                pass

        return response

    def update(self, request, *args, **kwargs):
        # pour être safe si un PUT est utilisé
        instance = self.get_object()
        old_status = instance.statut

        role = getattr(request.user, "role", None)
        if role in ("candidate", "employee") and "statut" in request.data:
            raise PermissionDenied("Un candidat ne peut pas modifier le statut de sa candidature.")

        response = super().update(request, *args, **kwargs)

        instance.refresh_from_db(fields=["statut"])
        if old_status != instance.statut:
            try:
                _apply_contract_signed_side_effects(instance)
            except Exception:
                pass
            try:
                _notify_status_changed(instance, old_status)
            except Exception:
                pass

        return response


    @action(detail=True, methods=["get"], url_path="cv")
    def download_cv(self, request, pk=None):
        """Télécharger le CV associé à la candidature.

        - Si la candidature référence un Document (cv_document), on stream le fichier du Document.
        - Sinon, si cv_file est présent, on stream cv_file.
        """
        c = self.get_object()

        # 1) Document du profil
        if getattr(c, "cv_document_id", None):
            doc = getattr(c, "cv_document", None)
            if not doc:
                return Response({"detail": "CV introuvable."}, status=status.HTTP_404_NOT_FOUND)

            f = doc.file.open("rb")
            resp = FileResponse(f, as_attachment=True, filename=doc.original_name)

            if getattr(doc, "mime_type", None):
                resp["Content-Type"] = doc.mime_type
            resp["Content-Length"] = str(getattr(doc, "size", 0) or 0)
            return resp

        # 2) Upload directement dans la candidature
        cv_file = getattr(c, "cv_file", None)
        if not cv_file:
            return Response({"detail": "CV introuvable."}, status=status.HTTP_404_NOT_FOUND)

        f = cv_file.open("rb")
        filename = cv_file.name.split("/")[-1]
        resp = FileResponse(f, as_attachment=True, filename=filename)

        mime, _ = mimetypes.guess_type(filename)
        if mime:
            resp["Content-Type"] = mime
        try:
            resp["Content-Length"] = str(cv_file.size)
        except Exception:
            pass

        return resp


def _full_name(u: User) -> str:
    nom = getattr(u, "nom", "") or ""
    prenom = getattr(u, "prenom", "") or ""
    full = f"{prenom} {nom}".strip()
    return full or getattr(u, "email", "Utilisateur")


def _status_label(value: str) -> str:
    # labels FR (pour message notif)
    mapping = {
        Candidature.Status.ENVOYEE: "Envoyée",
        Candidature.Status.QUALIFICATION_INTERNE: "Qualification interne",
        Candidature.Status.FIRST_INTERVIEW: "1er entretien",
        Candidature.Status.SECOND_INTERVIEW: "2e entretien",
        Candidature.Status.CONTRACT_PROPOSAL: "Proposition de contrat",
        Candidature.Status.CONTRACT_SIGNED: "Contrat signé",
        Candidature.Status.REFUSEE: "Refusée",
    }
    return mapping.get(value, value)


def _notify_new_application(c: Candidature) -> None:
    offer = c.offer
    candidate = c.candidate

    title = "Nouvelle candidature"
    body = f"{_full_name(candidate)} a postulé à l'offre \"{offer.titre}\"."

    data = {
        "candidatureId": str(c.id),
        "offerId": str(offer.id),
        "candidateId": str(candidate.id),
    }

    recipients = []

    # admins: tous
    recipients.extend(User.objects.filter(role="admin", is_active=True).only("id"))

    # manager: uniquement si l'offre a été créée par un manager
    created_by = getattr(offer, "created_by", None)
    if created_by and getattr(created_by, "role", None) == "manager" and getattr(created_by, "is_active", True):
        recipients.append(created_by)

    # dédoublonnage
    uniq_ids = set()
    uniq = []
    for r in recipients:
        rid = str(getattr(r, "id", ""))
        if not rid or rid in uniq_ids:
            continue
        uniq_ids.add(rid)
        uniq.append(r)

    Notification.objects.bulk_create(
        [
            Notification(
                recipient=r,
                title=title,
                body=body,
                category=Notification.Category.OFFERS,
                type=Notification.Type.APPLICATION_SUBMITTED,
                data=data,
            )
            for r in uniq
        ]
    )


def _notify_status_changed(c: Candidature, old_status: str) -> None:
    # notif candidat
    offer = c.offer
    new_label = _status_label(c.statut)
    old_label = _status_label(old_status)

    Notification.objects.create(
        recipient=c.candidate,
        title="Statut de candidature mis à jour",
        body=f"Votre candidature pour \"{offer.titre}\" est passée de \"{old_label}\" à \"{new_label}\".",
        category=Notification.Category.UPDATES,
        type=Notification.Type.APPLICATION_STATUS_CHANGED,
        data={
            "candidatureId": str(c.id),
            "offerId": str(offer.id),
            "newStatus": c.statut,
            "oldStatus": old_status,
        },
    )

def _apply_contract_signed_side_effects(c: Candidature) -> None:
    if c.statut != Candidature.Status.CONTRACT_SIGNED:
        return

    candidate = c.candidate
    offer = c.offer

    recruiter = getattr(offer, "recruiter", None)
    creator = getattr(offer, "created_by", None)
    target_department_id = (
        getattr(recruiter, "department_id", None)
        or getattr(creator, "department_id", None)
        or getattr(offer, "department_id", None)
    )

    fields_to_update = []

    if getattr(candidate, "role", None) != "employee":
        candidate.role = "employee"
        fields_to_update.append("role")

    if target_department_id and str(getattr(candidate, "department_id", "")) != str(target_department_id):
        candidate.department_id = target_department_id
        fields_to_update.append("department")

    if fields_to_update:
        candidate.save(update_fields=fields_to_update)
