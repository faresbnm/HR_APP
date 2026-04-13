from django.db.models import Q, Count
from rest_framework import viewsets
from rest_framework.permissions import IsAuthenticated
from .models import Offer
from .serializers import OfferReadSerializer, OfferWriteSerializer
from .permissions import OfferAccessPolicy


class OfferViewSet(viewsets.ModelViewSet):
    permission_classes = [IsAuthenticated, OfferAccessPolicy]
    queryset = Offer.objects.select_related("department", "recruiter").all()

    def get_serializer_class(self):
        if self.request.method in ("POST", "PUT", "PATCH"):
            return OfferWriteSerializer
        return OfferReadSerializer

    def get_queryset(self):
        qs = super().get_queryset()
        u = self.request.user
        role = getattr(u, "role", None)

        # base role filtering
        if role not in ("admin", "manager"):
            qs = qs.filter(statut=Offer.Status.PUBLIEE)
        elif role == "manager":
            dept_id = getattr(u, "department_id", None)
            qs = qs.filter(department_id=dept_id)

        # Compteur de candidatures (utile dans la liste des offres côté Admin/Manager)
        qs = qs.annotate(candidatures_count=Count("candidatures", distinct=True))

        # query params (sans catégorie)
        qp = self.request.query_params

        q = (qp.get("q") or "").strip()
        if q:
            qs = qs.filter(
                Q(titre__icontains=q)
                | Q(entreprise__icontains=q)
                | Q(lieu__icontains=q)
                | Q(description__icontains=q)
            )

        lieu = (qp.get("lieu") or "").strip()
        if lieu:
            qs = qs.filter(lieu__icontains=lieu)

        mode = (qp.get("modeTravail") or qp.get("mode_travail") or "").strip()
        if mode:
            qs = qs.filter(mode_travail=mode)

        contrat = (qp.get("typeContrat") or qp.get("type_contrat") or "").strip()
        if contrat:
            qs = qs.filter(type_contrat=contrat)

        min_sal = (qp.get("minSalaireK") or qp.get("min_salaire_k") or "").strip()
        if min_sal:
            try:
                v = int(min_sal)
                qs = qs.filter(salaire_max_k__gte=v)
            except ValueError:
                pass

        sort = (qp.get("sort") or "recent").strip()
        if sort == "salaryAsc":
            qs = qs.order_by("salaire_min_k", "-updated_at")
        elif sort == "salaryDesc":
            qs = qs.order_by("-salaire_min_k", "-updated_at")
        elif sort == "titleAZ":
            qs = qs.order_by("titre", "-updated_at")
        else:
            qs = qs.order_by("-updated_at")

        return qs