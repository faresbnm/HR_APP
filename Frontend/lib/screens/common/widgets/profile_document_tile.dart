import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../models/utilisateur.dart';

class ProfileDocumentTile extends StatelessWidget {
  final ProfileDocument doc;

  final VoidCallback? onOpen;
  final VoidCallback? onDownload;
  final VoidCallback? onDelete;

  const ProfileDocumentTile({
    super.key,
    required this.doc,
    this.onOpen,
    this.onDownload,
    this.onDelete,
  });

  static const _card = Color(0xFF101F2A);
  static const _muted = Color(0xFF7D8A97);

  @override
  Widget build(BuildContext context) {
    final date = DateFormat('dd/MM/yyyy').format(doc.updatedAt);
    final ext = _extension(doc.name);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          _docIcon(ext),
          const SizedBox(width: 10),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  doc.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Mis à jour le $date',
                  style: const TextStyle(
                    color: _muted,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // Ouvrir
          IconButton(
            tooltip: 'Ouvrir',
            onPressed: onOpen,
            icon: const Icon(Icons.open_in_new, color: Colors.white70, size: 20),
          ),

          // Télécharger
          IconButton(
            tooltip: 'Télécharger',
            onPressed: onDownload,
            icon: const Icon(Icons.download_rounded, color: Colors.white70, size: 20),
          ),

          // Supprimer
          if (onDelete != null)
            IconButton(
              tooltip: 'Supprimer',
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline, color: Colors.white70, size: 20),
            ),
        ],
      ),
    );
  }

  String _extension(String name) {
    final i = name.lastIndexOf('.');
    if (i == -1) return '';
    return name.substring(i + 1).toLowerCase();
  }

  Widget _docIcon(String ext) {
    IconData icon = Icons.insert_drive_file_outlined;

    if (ext == 'pdf') icon = Icons.picture_as_pdf_outlined;
    if (ext == 'doc' || ext == 'docx') icon = Icons.description_outlined;
    if (ext == 'png' || ext == 'jpg' || ext == 'jpeg') icon = Icons.image_outlined;

    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Icon(icon, color: Colors.white70, size: 20),
    );
  }
}
