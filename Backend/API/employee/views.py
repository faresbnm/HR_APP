from django.utils import timezone
from uuid import uuid4
from rest_framework import mixins, status, viewsets
from rest_framework.decorators import action
from rest_framework.exceptions import PermissionDenied
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response

from accounts.models import User
from documents.models import Document
from notifications.models import Notification
from organization.models import Department

from .models import Demande, EmployeeIntegration, InterviewFeedback, OnboardingConfig
from .permissions import (
    DemandeAccessPolicy,
    IntegrationAccessPolicy,
    InterviewFeedbackAccessPolicy,
    OnboardingConfigAccessPolicy,
)
from .serializers import (
    DemandeSerializer,
    EmployeeIntegrationSerializer,
    InterviewFeedbackSerializer,
    OnboardingConfigSerializer,
)


class DemandeViewSet(viewsets.ModelViewSet):
    permission_classes = [IsAuthenticated, DemandeAccessPolicy]
    serializer_class = DemandeSerializer
    queryset = Demande.objects.select_related("requester").all()

    def get_queryset(self):
        qs = super().get_queryset()
        u = self.request.user
        role = getattr(u, "role", None)
        if role in ("employee", "candidate"):
            return qs.filter(requester=u)
        if role == "manager":
            dept_id = getattr(u, "department_id", None)
            if dept_id:
                return qs.filter(requester__department_id=dept_id)
            return qs.none()
        return qs

    def perform_create(self, serializer):
        demande = serializer.save(requester=self.request.user)
        try:
            _notify_new_demande(demande)
        except Exception:
            pass

    def perform_update(self, serializer):
        instance = self.get_object()
        old_status = instance.statut
        role = getattr(self.request.user, "role", None)

        if role in ("employee", "candidate"):
            validated = serializer.validated_data
            if "statut" in validated or "manager_comment" in validated:
                raise PermissionDenied("You cannot modify status/comment.")

        serializer.save()
        instance.refresh_from_db()
        historique = list(instance.historique or [])
        historique.append(
            {
                "titre": "Demande mise a jour",
                "date": timezone.now().isoformat(),
                "details": "Modification des informations de la demande",
            }
        )

        status_changed = old_status != instance.statut
        if status_changed and instance.statut in (
            Demande.Statut.APPROUVEE,
            Demande.Statut.REJETEE,
        ):
            try:
                _notify_demande_status_changed(
                    demande=instance,
                    old_status=old_status,
                    actor=self.request.user,
                )
            except Exception:
                pass
            Document.objects.filter(
                kind=Document.Kind.DEMANDE_ATTACHMENT,
                demande_id=instance.id,
            ).delete()
            instance.pieces_jointes = []
            historique.append(
                {
                    "titre": "Pieces jointes nettoyees",
                    "date": timezone.now().isoformat(),
                    "details": "Suppression automatique apres validation finale",
                }
            )

        instance.historique = historique
        instance.save(update_fields=["pieces_jointes", "historique", "updated_at"])

    @action(detail=True, methods=["post"], url_path="justification")
    def add_justification(self, request, pk=None):
        demande = self.get_object()
        name = (request.data.get("name") or "").strip()
        url = (request.data.get("url") or "").strip()
        local_path = (request.data.get("localPath") or "").strip()
        document_id = (request.data.get("documentId") or "").strip()
        if not name:
            return Response({"detail": "name is required."}, status=status.HTTP_400_BAD_REQUEST)

        if document_id:
            exists = Document.objects.filter(
                pk=document_id,
                owner=request.user,
                kind=Document.Kind.DEMANDE_ATTACHMENT,
                demande_id=demande.id,
            ).exists()
            if not exists:
                return Response(
                    {"detail": "documentId invalide pour cette demande."},
                    status=status.HTTP_400_BAD_REQUEST,
                )

        auto_url = url
        if not auto_url and document_id:
            auto_url = f"/documents/{document_id}/download/"

        pieces = list(demande.pieces_jointes or [])
        pieces.append(
            {
                "name": name,
                "url": auto_url or None,
                "localPath": local_path or None,
                "documentId": document_id or None,
            }
        )
        demande.pieces_jointes = pieces

        historique = list(demande.historique or [])
        historique.append(
            {
                "titre": "Justificatif ajoute",
                "date": timezone.now().isoformat(),
                "details": name,
            }
        )
        demande.historique = historique
        demande.save(update_fields=["pieces_jointes", "historique", "updated_at"])
        return Response(DemandeSerializer(demande).data)


def _full_name(u: User) -> str:
    nom = getattr(u, "nom", "") or ""
    prenom = getattr(u, "prenom", "") or ""
    full = f"{prenom} {nom}".strip()
    return full or getattr(u, "email", "Utilisateur")


def _demande_status_label(value: str) -> str:
    mapping = {
        Demande.Statut.EN_ATTENTE: "En attente",
        Demande.Statut.APPROUVEE: "Approuvee",
        Demande.Statut.REJETEE: "Rejetee",
        Demande.Statut.CORRECTION_DEMANDEE: "Correction demandee",
    }
    return mapping.get(value, value)


def _notify_new_demande(demande: Demande) -> None:
    # demande explicite: notifier admin quand un employee envoie une demande
    if getattr(demande.requester, "role", None) != "employee":
        return

    recipients = User.objects.filter(role="admin", is_active=True).only("id")
    title = "Nouvelle demande employee"
    body = f"{_full_name(demande.requester)} a envoye la demande \"{demande.titre}\"."
    data = {
        "demandeId": str(demande.id),
        "requesterId": str(demande.requester_id),
        "status": demande.statut,
    }
    Notification.objects.bulk_create(
        [
            Notification(
                recipient=r,
                title=title,
                body=body,
                category=Notification.Category.APPROVALS,
                type=Notification.Type.REQUEST_SUBMITTED,
                data=data,
            )
            for r in recipients
        ]
    )


def _notify_demande_status_changed(
    demande: Demande,
    old_status: str,
    actor: User,
) -> None:
    # demande explicite: employee notifie quand admin approuve/rejette
    if getattr(demande.requester, "role", None) != "employee":
        return
    if getattr(actor, "role", None) != "admin":
        return
    if demande.statut not in (Demande.Statut.APPROUVEE, Demande.Statut.REJETEE):
        return

    new_label = _demande_status_label(demande.statut)
    old_label = _demande_status_label(old_status)
    title = "Statut de votre demande mis a jour"
    body = (
        f'Votre demande "{demande.titre}" est passee de "{old_label}" a "{new_label}".'
    )
    Notification.objects.create(
        recipient=demande.requester,
        title=title,
        body=body,
        category=Notification.Category.UPDATES,
        type=Notification.Type.REQUEST_STATUS_CHANGED,
        data={
            "demandeId": str(demande.id),
            "oldStatus": old_status,
            "newStatus": demande.statut,
            "actorId": str(actor.id),
        },
    )

    @action(detail=True, methods=["post"], url_path="justification/remove")
    def remove_justification(self, request, pk=None):
        demande = self.get_object()
        document_id = (request.data.get("documentId") or "").strip()
        name = (request.data.get("name") or "").strip()

        pieces = list(demande.pieces_jointes or [])
        if not pieces:
            return Response({"detail": "Aucune piece jointe."}, status=status.HTTP_400_BAD_REQUEST)

        remove_index = None
        removed_piece = None
        for i, piece in enumerate(pieces):
            p_doc_id = str(piece.get("documentId") or "").strip()
            p_name = str(piece.get("name") or "").strip()
            if document_id and p_doc_id and p_doc_id == document_id:
                remove_index = i
                removed_piece = piece
                break
            if not document_id and name and p_name == name:
                remove_index = i
                removed_piece = piece
                break

        if remove_index is None:
            return Response({"detail": "Piece jointe introuvable."}, status=status.HTTP_404_NOT_FOUND)

        popped = pieces.pop(remove_index)
        demande.pieces_jointes = pieces

        doc_id_to_delete = (popped.get("documentId") or "").strip()
        if doc_id_to_delete:
            Document.objects.filter(
                pk=doc_id_to_delete,
                owner=request.user,
                kind=Document.Kind.DEMANDE_ATTACHMENT,
                demande_id=demande.id,
            ).delete()

        historique = list(demande.historique or [])
        historique.append(
            {
                "titre": "Justificatif supprime",
                "date": timezone.now().isoformat(),
                "details": (removed_piece or {}).get("name") or name or "Piece jointe",
            }
        )
        demande.historique = historique
        demande.save(update_fields=["pieces_jointes", "historique", "updated_at"])
        return Response(DemandeSerializer(demande).data)


class EmployeeIntegrationViewSet(
    mixins.CreateModelMixin,
    mixins.DestroyModelMixin,
    mixins.ListModelMixin,
    mixins.RetrieveModelMixin,
    viewsets.GenericViewSet,
):
    permission_classes = [IsAuthenticated, IntegrationAccessPolicy]
    serializer_class = EmployeeIntegrationSerializer
    queryset = EmployeeIntegration.objects.select_related("employee", "manager").all()

    def get_queryset(self):
        qs = super().get_queryset()
        u = self.request.user
        role = getattr(u, "role", None)
        employee_id = self.request.query_params.get("employeeId")
        if role == "employee":
            qs = qs.filter(employee=u)
        elif role == "manager":
            dept_id = getattr(u, "department_id", None)
            if dept_id:
                qs = qs.filter(employee__department_id=dept_id)
            else:
                qs = qs.none()
        if employee_id:
            qs = qs.filter(employee_id=employee_id)
        return qs

    def _forbidden_unless_staff(self, request):
        role = getattr(request.user, "role", None)
        if role not in ("admin", "manager"):
            return Response({"detail": "Action reservee au staff."}, status=status.HTTP_403_FORBIDDEN)
        return None

    def _forbidden_unless_staff_or_employee(self, request):
        role = getattr(request.user, "role", None)
        if role not in ("admin", "manager", "employee"):
            return Response({"detail": "Action reservee."}, status=status.HTTP_403_FORBIDDEN)
        return None

    def _forbidden_unless_admin(self, request):
        role = getattr(request.user, "role", None)
        if role != "admin":
            return Response({"detail": "Action reservee a l admin."}, status=status.HTTP_403_FORBIDDEN)
        return None

    def create(self, request, *args, **kwargs):
        blocked = self._forbidden_unless_staff(request)
        if blocked:
            return blocked

        employee_id = request.data.get("employeeId")
        manager_id = request.data.get("managerId")
        job_title = (request.data.get("jobTitle") or "").strip()
        department = (request.data.get("department") or "").strip()
        start_date_raw = request.data.get("startDate")

        if not employee_id:
            return Response({"detail": "employeeId is required."}, status=status.HTTP_400_BAD_REQUEST)
        try:
            employee = User.objects.get(pk=employee_id)
        except User.DoesNotExist:
            return Response({"detail": "Employee not found."}, status=status.HTTP_404_NOT_FOUND)
        if EmployeeIntegration.objects.filter(employee_id=employee_id).exists():
            return Response(
                {"detail": "This employee already has an integration."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        manager = None
        if manager_id:
            try:
                manager = User.objects.get(pk=manager_id)
            except User.DoesNotExist:
                return Response({"detail": "Manager not found."}, status=status.HTTP_404_NOT_FOUND)

        start_date = timezone.now()
        if start_date_raw:
            parsed = timezone.datetime.fromisoformat(str(start_date_raw).replace("Z", "+00:00"))
            if parsed.tzinfo is None:
                parsed = timezone.make_aware(parsed)
            start_date = parsed

        tasks = list(request.data.get("tasks") or [])
        if not tasks:
            cfg = OnboardingConfig.objects.order_by("id").first()
            default_tasks = list(getattr(cfg, "default_tasks", []) or [])
            seeded = []
            for t in default_tasks:
                title = str(t.get("title") or "").strip()
                if not title:
                    continue
                seeded.append(
                    {
                        "id": f"tsk_{uuid4().hex[:12]}",
                        "title": title,
                        "tag": str(t.get("ownerTag") or "RH").strip() or "RH",
                        "isDone": bool(t.get("doneByDefault") is True),
                        "completedAt": timezone.now().isoformat() if bool(t.get("doneByDefault") is True) else None,
                        "dueDate": None,
                    }
                )
            tasks = seeded
        objectives = list(request.data.get("objectives") or [])
        if not objectives:
            objectives = [
                {
                    "id": "obj_30",
                    "days": 30,
                    "title": "Objectif 30 jours",
                    "progress": 0.0,
                },
                {
                    "id": "obj_60",
                    "days": 60,
                    "title": "Objectif 60 jours",
                    "progress": 0.0,
                },
                {
                    "id": "obj_90",
                    "days": 90,
                    "title": "Objectif 90 jours",
                    "progress": 0.0,
                },
            ]

        integration = EmployeeIntegration.objects.create(
            employee=employee,
            manager=manager,
            job_title=job_title,
            department=department,
            start_date=start_date,
            status=EmployeeIntegration.Status.EN_COURS,
            tasks=tasks,
            comments=[],
            documents=[],
            trainings=list(request.data.get("trainings") or []),
            objectives=objectives,
        )
        return Response(
            EmployeeIntegrationSerializer(integration).data,
            status=status.HTTP_201_CREATED,
        )

    @action(detail=False, methods=["get"], url_path="lookups")
    def lookups(self, request):
        blocked = self._forbidden_unless_staff(request)
        if blocked:
            return blocked

        role = getattr(request.user, "role", None)
        dept_id = getattr(request.user, "department_id", None)

        employees_qs = User.objects.filter(role="employee")
        if role == "manager":
            if dept_id:
                employees_qs = employees_qs.filter(department_id=dept_id)
            else:
                employees_qs = employees_qs.none()

        integrated_ids = EmployeeIntegration.objects.values_list("employee_id", flat=True)
        employees_qs = employees_qs.exclude(id__in=integrated_ids)

        employees = []
        for u in employees_qs.order_by("prenom", "nom"):
            full = f"{getattr(u, 'prenom', '')} {getattr(u, 'nom', '')}".strip()
            employees.append(
                {
                    "id": str(u.id),
                    "name": full or getattr(u, "email", ""),
                }
            )

        if role == "manager":
            dep_name = ""
            if getattr(request.user, "department", None):
                dep_name = (getattr(request.user.department, "name", "") or "").strip()
            departments = [dep_name] if dep_name else []
            managers = [
                {
                    "id": str(request.user.id),
                    "name": (
                        f"{getattr(request.user, 'prenom', '')} {getattr(request.user, 'nom', '')}".strip()
                        or getattr(request.user, "email", "")
                    ),
                }
            ]
        else:
            departments = [
                (d.name or "").strip()
                for d in Department.objects.all().order_by("name")
                if (d.name or "").strip()
            ]
            managers = []
            for u in User.objects.filter(role__in=["admin", "manager"]).order_by("prenom", "nom"):
                full = f"{getattr(u, 'prenom', '')} {getattr(u, 'nom', '')}".strip()
                managers.append({"id": str(u.id), "name": full or getattr(u, "email", "")})

        return Response(
            {
                "employees": employees,
                "departments": departments,
                "managers": managers,
            }
        )

    def destroy(self, request, *args, **kwargs):
        blocked = self._forbidden_unless_admin(request)
        if blocked:
            return blocked
        return super().destroy(request, *args, **kwargs)

    @action(detail=True, methods=["patch"], url_path=r"tasks/(?P<task_id>[^/]+)/status")
    def update_task_status(self, request, pk=None, task_id=None):
        integration = self.get_object()
        is_done = request.data.get("isDone")
        if is_done is None:
            return Response({"detail": "isDone is required."}, status=status.HTTP_400_BAD_REQUEST)

        tasks = list(integration.tasks or [])
        changed = False
        for task in tasks:
            if str(task.get("id")) == str(task_id):
                task["isDone"] = bool(is_done)
                task["completedAt"] = timezone.now().isoformat() if bool(is_done) else None
                changed = True
                break
        if not changed:
            return Response({"detail": "Task not found."}, status=status.HTTP_404_NOT_FOUND)

        integration.tasks = tasks
        integration.save(update_fields=["tasks", "updated_at"])
        return Response(EmployeeIntegrationSerializer(integration).data)

    @action(detail=True, methods=["post"], url_path="tasks")
    def add_task(self, request, pk=None):
        blocked = self._forbidden_unless_staff(request)
        if blocked:
            return blocked
        integration = self.get_object()
        title = (request.data.get("title") or "").strip()
        if not title:
            return Response({"detail": "title is required."}, status=status.HTTP_400_BAD_REQUEST)
        tag = (request.data.get("tag") or "RH").strip() or "RH"
        due_date = request.data.get("dueDate")
        task = {
            "id": f"tsk_{uuid4().hex[:12]}",
            "title": title,
            "tag": tag,
            "isDone": False,
            "completedAt": None,
            "dueDate": str(due_date) if due_date else None,
        }
        tasks = list(integration.tasks or [])
        tasks.append(task)
        integration.tasks = tasks
        integration.save(update_fields=["tasks", "updated_at"])
        return Response(EmployeeIntegrationSerializer(integration).data, status=status.HTTP_201_CREATED)

    @action(detail=True, methods=["delete"], url_path=r"tasks/(?P<task_id>[^/]+)")
    def remove_task(self, request, pk=None, task_id=None):
        blocked = self._forbidden_unless_staff(request)
        if blocked:
            return blocked
        integration = self.get_object()
        tasks = [t for t in (integration.tasks or []) if str(t.get("id")) != str(task_id)]
        integration.tasks = tasks
        integration.save(update_fields=["tasks", "updated_at"])
        return Response(EmployeeIntegrationSerializer(integration).data)

    @action(detail=True, methods=["post"], url_path="comments")
    def add_comment(self, request, pk=None):
        integration = self.get_object()
        message = (request.data.get("message") or "").strip()
        if not message:
            return Response({"detail": "message is required."}, status=status.HTTP_400_BAD_REQUEST)

        u = request.user
        comments = list(integration.comments or [])
        comments.append(
            {
                "id": f"cmt_{timezone.now().timestamp()}",
                "authorName": f"{getattr(u, 'prenom', '')} {getattr(u, 'nom', '')}".strip() or u.email,
                "authorRole": getattr(u, "role", ""),
                "message": message,
                "createdAt": timezone.now().isoformat(),
            }
        )
        integration.comments = comments
        integration.save(update_fields=["comments", "updated_at"])
        return Response(EmployeeIntegrationSerializer(integration).data, status=status.HTTP_201_CREATED)

    @action(detail=True, methods=["post"], url_path="trainings")
    def add_training(self, request, pk=None):
        blocked = self._forbidden_unless_staff(request)
        if blocked:
            return blocked
        integration = self.get_object()
        title = (request.data.get("title") or "").strip()
        steps = list(request.data.get("steps") or [])
        if not title:
            return Response({"detail": "title is required."}, status=status.HTTP_400_BAD_REQUEST)
        trainings = list(integration.trainings or [])
        trainings.append(
            {
                "id": f"tr_{timezone.now().timestamp()}",
                "title": title,
                "steps": [str(s) for s in steps],
                "doneSteps": 0,
                "status": "not_started",
            }
        )
        integration.trainings = trainings
        integration.save(update_fields=["trainings", "updated_at"])
        return Response(EmployeeIntegrationSerializer(integration).data, status=status.HTTP_201_CREATED)

    @action(detail=True, methods=["delete"], url_path=r"trainings/(?P<training_id>[^/]+)")
    def remove_training(self, request, pk=None, training_id=None):
        blocked = self._forbidden_unless_staff(request)
        if blocked:
            return blocked
        integration = self.get_object()
        trainings = [t for t in (integration.trainings or []) if str(t.get("id")) != str(training_id)]
        integration.trainings = trainings
        integration.save(update_fields=["trainings", "updated_at"])
        return Response(EmployeeIntegrationSerializer(integration).data)

    @action(detail=True, methods=["patch"], url_path=r"trainings/(?P<training_id>[^/]+)/advance")
    def advance_training(self, request, pk=None, training_id=None):
        blocked = self._forbidden_unless_staff_or_employee(request)
        if blocked:
            return blocked
        integration = self.get_object()
        delta = int(request.data.get("delta") or 0)
        trainings = list(integration.trainings or [])
        for tr in trainings:
            if str(tr.get("id")) != str(training_id):
                continue
            steps = list(tr.get("steps") or [])
            total = len(steps)
            done = int(tr.get("doneSteps") or 0)
            done = max(0, min(total, done + delta))
            tr["doneSteps"] = done
            if done <= 0:
                tr["status"] = "not_started"
            elif done >= total and total > 0:
                tr["status"] = "completed"
            else:
                tr["status"] = "in_progress"
            break
        integration.trainings = trainings
        integration.save(update_fields=["trainings", "updated_at"])
        return Response(EmployeeIntegrationSerializer(integration).data)

    @action(detail=True, methods=["patch"], url_path=r"trainings/(?P<training_id>[^/]+)/set-progress")
    def set_training_progress(self, request, pk=None, training_id=None):
        blocked = self._forbidden_unless_staff_or_employee(request)
        if blocked:
            return blocked
        integration = self.get_object()
        done_steps_raw = request.data.get("doneSteps")
        if done_steps_raw is None:
            return Response({"detail": "doneSteps is required."}, status=status.HTTP_400_BAD_REQUEST)
        try:
            done_steps = int(done_steps_raw)
        except (TypeError, ValueError):
            return Response({"detail": "doneSteps must be an integer."}, status=status.HTTP_400_BAD_REQUEST)

        trainings = list(integration.trainings or [])
        found = False
        for tr in trainings:
            if str(tr.get("id")) != str(training_id):
                continue
            steps = list(tr.get("steps") or [])
            total = len(steps)
            done = max(0, min(total, done_steps))
            tr["doneSteps"] = done
            if done <= 0:
                tr["status"] = "not_started"
            elif done >= total and total > 0:
                tr["status"] = "completed"
            else:
                tr["status"] = "in_progress"
            found = True
            break
        if not found:
            return Response({"detail": "Training not found."}, status=status.HTTP_404_NOT_FOUND)

        integration.trainings = trainings
        integration.save(update_fields=["trainings", "updated_at"])
        return Response(EmployeeIntegrationSerializer(integration).data)

    @action(detail=True, methods=["post"], url_path=r"trainings/(?P<training_id>[^/]+)/steps")
    def add_training_step(self, request, pk=None, training_id=None):
        blocked = self._forbidden_unless_staff(request)
        if blocked:
            return blocked
        integration = self.get_object()
        step = (request.data.get("step") or "").strip()
        if not step:
            return Response({"detail": "step is required."}, status=status.HTTP_400_BAD_REQUEST)
        trainings = list(integration.trainings or [])
        for tr in trainings:
            if str(tr.get("id")) == str(training_id):
                steps = list(tr.get("steps") or [])
                steps.append(step)
                tr["steps"] = steps
                break
        integration.trainings = trainings
        integration.save(update_fields=["trainings", "updated_at"])
        return Response(EmployeeIntegrationSerializer(integration).data, status=status.HTTP_201_CREATED)

    @action(detail=True, methods=["patch"], url_path=r"trainings/(?P<training_id>[^/]+)/steps/(?P<step_index>\d+)")
    def update_training_step(self, request, pk=None, training_id=None, step_index=None):
        blocked = self._forbidden_unless_staff(request)
        if blocked:
            return blocked
        integration = self.get_object()
        step = (request.data.get("step") or "").strip()
        if not step:
            return Response({"detail": "step is required."}, status=status.HTTP_400_BAD_REQUEST)
        idx = int(step_index)
        trainings = list(integration.trainings or [])
        for tr in trainings:
            if str(tr.get("id")) == str(training_id):
                steps = list(tr.get("steps") or [])
                if idx < 0 or idx >= len(steps):
                    return Response({"detail": "step index out of range."}, status=status.HTTP_400_BAD_REQUEST)
                steps[idx] = step
                tr["steps"] = steps
                break
        integration.trainings = trainings
        integration.save(update_fields=["trainings", "updated_at"])
        return Response(EmployeeIntegrationSerializer(integration).data)

    @action(detail=True, methods=["delete"], url_path=r"trainings/(?P<training_id>[^/]+)/steps/(?P<step_index>\d+)")
    def remove_training_step(self, request, pk=None, training_id=None, step_index=None):
        blocked = self._forbidden_unless_staff(request)
        if blocked:
            return blocked
        integration = self.get_object()
        idx = int(step_index)
        trainings = list(integration.trainings or [])
        for tr in trainings:
            if str(tr.get("id")) == str(training_id):
                steps = list(tr.get("steps") or [])
                if idx < 0 or idx >= len(steps):
                    return Response({"detail": "step index out of range."}, status=status.HTTP_400_BAD_REQUEST)
                steps.pop(idx)
                tr["steps"] = steps
                break
        integration.trainings = trainings
        integration.save(update_fields=["trainings", "updated_at"])
        return Response(EmployeeIntegrationSerializer(integration).data)

    @action(detail=True, methods=["patch"], url_path=r"objectives/(?P<days>\d+)")
    def update_objective(self, request, pk=None, days=None):
        blocked = self._forbidden_unless_staff(request)
        if blocked:
            return blocked
        integration = self.get_object()
        days_i = int(days)
        title = request.data.get("title")
        progress = request.data.get("progress")
        objectives = list(integration.objectives or [])
        found = False
        for obj in objectives:
            if int(obj.get("days") or 0) == days_i:
                if title is not None:
                    obj["title"] = str(title)
                if progress is not None:
                    p = float(progress)
                    obj["progress"] = max(0.0, min(1.0, p))
                found = True
                break
        if not found:
            objectives.append(
                {
                    "id": f"obj_{days_i}",
                    "days": days_i,
                    "title": str(title or f"Objectif {days_i} jours"),
                    "progress": max(0.0, min(1.0, float(progress or 0))),
                }
            )
        integration.objectives = objectives
        integration.save(update_fields=["objectives", "updated_at"])
        return Response(EmployeeIntegrationSerializer(integration).data)


class OnboardingConfigViewSet(viewsets.GenericViewSet):
    permission_classes = [IsAuthenticated, OnboardingConfigAccessPolicy]
    serializer_class = OnboardingConfigSerializer
    queryset = OnboardingConfig.objects.all()

    def get_object(self):
        obj = OnboardingConfig.objects.order_by("id").first()
        if obj:
            return obj
        return OnboardingConfig.objects.create(
            welcome_message="Bienvenue dans votre parcours d integration.",
            default_tasks=[],
            required_documents=[],
            department_trainings=[],
        )

    @action(detail=False, methods=["get", "put", "patch"], url_path="current")
    def current(self, request):
        instance = self.get_object()
        if request.method == "GET":
            return Response(self.get_serializer(instance).data)

        partial = request.method == "PATCH"
        serializer = self.get_serializer(instance, data=request.data, partial=partial)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return Response(serializer.data)


class InterviewFeedbackViewSet(
    mixins.CreateModelMixin,
    mixins.ListModelMixin,
    mixins.RetrieveModelMixin,
    viewsets.GenericViewSet,
):
    permission_classes = [IsAuthenticated, InterviewFeedbackAccessPolicy]
    serializer_class = InterviewFeedbackSerializer
    queryset = InterviewFeedback.objects.select_related("interview", "author", "interview__candidature__offer").all()

    def get_queryset(self):
        qs = super().get_queryset()
        u = self.request.user
        role = getattr(u, "role", None)
        interview_id = self.request.query_params.get("interviewId")
        if interview_id:
            qs = qs.filter(interview_id=interview_id)
        if role in ("employee", "candidate"):
            return qs.filter(author=u)
        if role == "manager":
            dept_id = getattr(u, "department_id", None)
            if not dept_id:
                return qs.none()
            return qs.filter(interview__candidature__offer__department_id=dept_id)
        return qs
