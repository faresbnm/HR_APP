from rest_framework import status, viewsets
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response

from notifications.models import Notification

from .models import Interview
from .permissions import InterviewAccessPolicy
from .serializers import InterviewReadSerializer, InterviewWriteSerializer


class InterviewViewSet(viewsets.ModelViewSet):
    permission_classes = [IsAuthenticated, InterviewAccessPolicy]
    queryset = Interview.objects.select_related("candidature", "candidate", "created_by", "candidature__offer").prefetch_related("interviewers").all()

    def get_queryset(self):
        qs = super().get_queryset()
        u = self.request.user
        role = getattr(u, "role", None)

        if role in ("candidate", "employee"):
            qs = qs.filter(candidate=u)
        elif role == "manager":
            dept_id = getattr(u, "department_id", None)
            qs = qs.filter(candidature__offer__department_id=dept_id)

        candidature_id = self.request.query_params.get("candidatureId")
        if candidature_id:
            qs = qs.filter(candidature_id=candidature_id)

        return qs

    def get_serializer_class(self):
        if self.action in ("create", "update", "partial_update"):
            return InterviewWriteSerializer
        return InterviewReadSerializer

    def create(self, request, *args, **kwargs):
        ser = self.get_serializer(data=request.data)
        ser.is_valid(raise_exception=True)
        interview = ser.save()

        try:
            _notify_interview_created(interview)
        except Exception:
            pass

        data = InterviewReadSerializer(interview, context=self.get_serializer_context()).data
        return Response(data, status=status.HTTP_201_CREATED)

    def partial_update(self, request, *args, **kwargs):
        interview = self.get_object()
        old_status = interview.statut
        old_debut = interview.debut
        old_fin = interview.fin

        response = super().partial_update(request, *args, **kwargs)

        interview.refresh_from_db()

        try:
            if old_status != Interview.Status.ANNULE and interview.statut == Interview.Status.ANNULE:
                _notify_interview_cancelled(interview)
            elif old_debut != interview.debut or old_fin != interview.fin:
                _notify_interview_rescheduled(interview)
        except Exception:
            pass

        return response


def _notify_interview_created(interview: Interview) -> None:
    offer_title = getattr(interview.candidature.offer, "titre", "offre")
    mode = interview.mode

    Notification.objects.create(
        recipient=interview.candidate,
        title="Nouvel entretien programme",
        body=f'Un entretien ({mode}) a ete cree pour votre candidature a "{offer_title}".',
        category=Notification.Category.UPDATES,
        type=Notification.Type.INTERVIEW_CREATED,
        data={
            "interviewId": str(interview.id),
            "candidatureId": str(interview.candidature_id),
            "offerId": str(interview.candidature.offer_id),
        },
    )


def _notify_interview_rescheduled(interview: Interview) -> None:
    offer_title = getattr(interview.candidature.offer, "titre", "offre")
    Notification.objects.create(
        recipient=interview.candidate,
        title="Entretien replanifie",
        body=f'Votre entretien pour "{offer_title}" a ete replanifie.',
        category=Notification.Category.UPDATES,
        type=Notification.Type.INTERVIEW_RESCHEDULED,
        data={
            "interviewId": str(interview.id),
            "candidatureId": str(interview.candidature_id),
            "offerId": str(interview.candidature.offer_id),
            "debut": interview.debut.isoformat(),
            "fin": interview.fin.isoformat(),
        },
    )


def _notify_interview_cancelled(interview: Interview) -> None:
    offer_title = getattr(interview.candidature.offer, "titre", "offre")
    Notification.objects.create(
        recipient=interview.candidate,
        title="Entretien annule",
        body=f'Votre entretien pour "{offer_title}" a ete annule.',
        category=Notification.Category.UPDATES,
        type=Notification.Type.INTERVIEW_CANCELLED,
        data={
            "interviewId": str(interview.id),
            "candidatureId": str(interview.candidature_id),
            "offerId": str(interview.candidature.offer_id),
            "motif": interview.motif_annulation or "",
        },
    )
