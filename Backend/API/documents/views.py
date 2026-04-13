from django.http import FileResponse, Http404
from rest_framework import generics, status
from rest_framework.parsers import MultiPartParser, FormParser
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from .models import Document
from .serializers import DocumentReadSerializer, DocumentCreateSerializer
from .permissions import IsOwnerOrManagerAdmin

class DocumentListCreateView(generics.ListCreateAPIView):
    permission_classes = [IsAuthenticated]
    parser_classes = [MultiPartParser, FormParser]

    def get_queryset(self):
        user = self.request.user
        role = getattr(user, "role", None)

        qs = Document.objects.all().order_by("-updated_at")

        # filtres optionnels ?owner=<uuid>&kind=cv
        owner = self.request.query_params.get("owner")
        kind = self.request.query_params.get("kind")
        demande_id = self.request.query_params.get("demandeId")
        if owner:
            qs = qs.filter(owner_id=owner)
        if kind:
            qs = qs.filter(kind=kind)
        if demande_id:
            qs = qs.filter(demande_id=demande_id)

        # si pas manager/admin => seulement ses docs
        if role not in ("admin", "manager"):
            qs = qs.filter(owner=user)

        return qs

    def get_serializer_class(self):
        if self.request.method == "POST":
            return DocumentCreateSerializer
        return DocumentReadSerializer

    def create(self, request, *args, **kwargs):
        serializer = DocumentCreateSerializer(data=request.data, context={"request": request})
        serializer.is_valid(raise_exception=True)
        doc = serializer.save()
        return Response(DocumentReadSerializer(doc).data, status=status.HTTP_201_CREATED)

class DocumentDeleteView(generics.DestroyAPIView):
    permission_classes = [IsAuthenticated, IsOwnerOrManagerAdmin]
    queryset = Document.objects.all()

class DocumentDownloadView(APIView):
    permission_classes = [IsAuthenticated, IsOwnerOrManagerAdmin]

    def get(self, request, pk):
        try:
            doc = Document.objects.get(pk=pk)
        except Document.DoesNotExist:
            raise Http404

        self.check_object_permissions(request, doc)

        # Réponse fichier (auth obligatoire)
        f = doc.file.open("rb")
        resp = FileResponse(f, as_attachment=True, filename=doc.original_name)

        # headers utiles
        if doc.mime_type:
            resp["Content-Type"] = doc.mime_type
        resp["Content-Length"] = str(doc.size)
        return resp
