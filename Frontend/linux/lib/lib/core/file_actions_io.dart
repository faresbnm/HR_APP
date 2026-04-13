import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../models/utilisateur.dart';

class FileActions {
  static const _uuid = Uuid();

  static Future<ProfileDocument?> pickDocument() async {
    final res = await FilePicker.platform.pickFiles(
      withData: true,
      allowMultiple: false,
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx', 'png', 'jpg', 'jpeg'],
    );
    if (res == null || res.files.isEmpty) return null;

    final f = res.files.first;
    final bytes = f.bytes;
    if (bytes == null || bytes.isEmpty) return null;

    return ProfileDocument(
      id: _uuid.v4(),
      name: f.name,
      updatedAt: DateTime.now(),
      bytes: bytes,
      mimeType: f.extension,
    );
  }

  static Future<void> open(ProfileDocument doc) async {
    // Écrit dans un fichier temporaire puis ouvre
    final dir = await getTemporaryDirectory();
    final safeName = doc.name.replaceAll(RegExp(r'[^\w\.\- ]'), '_');
    final path = '${dir.path}/$safeName';

    final file = File(path);
    await file.writeAsBytes(doc.bytes, flush: true);

    await OpenFilex.open(path);
  }

  static Future<void> download(ProfileDocument doc) async {
    // En "mock": on sauvegarde dans documents de l’app (accessible via gestionnaire fichiers selon OS)
    final dir = await getApplicationDocumentsDirectory();
    final safeName = doc.name.replaceAll(RegExp(r'[^\w\.\- ]'), '_');
    final path = '${dir.path}/$safeName';

    final file = File(path);
    await file.writeAsBytes(doc.bytes, flush: true);

    // Optionnel: ouvrir après sauvegarde
    await OpenFilex.open(path);
  }
}
