// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;

import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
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

    final Uint8List? bytes = f.bytes; // <-- utilise Uint8List => plus d'import "unused"
    if (bytes == null || bytes.isEmpty) return null;

    final ext = (f.extension ?? '').toLowerCase();

    return ProfileDocument(
      id: _uuid.v4(),
      name: f.name,
      updatedAt: DateTime.now(),
      bytes: bytes,
      mimeType: _mimeFromExtension(ext),
    );
  }

  static Future<void> open(ProfileDocument doc) async {
    final blob = html.Blob([doc.bytes], doc.mimeType);
    final url = html.Url.createObjectUrlFromBlob(blob);

    html.window.open(url, '_blank');

    // Révoquer pour éviter fuite mémoire
    html.Url.revokeObjectUrl(url);
  }

  static Future<void> download(ProfileDocument doc) async {
    final blob = html.Blob([doc.bytes], doc.mimeType);
    final url = html.Url.createObjectUrlFromBlob(blob);

    final a = html.AnchorElement(href: url)
      ..download = doc.name
      ..style.display = 'none';

    html.document.body?.children.add(a);
    a.click();
    a.remove();

    html.Url.revokeObjectUrl(url);
  }

  static String _mimeFromExtension(String ext) {
    switch (ext) {
      case 'pdf':
        return 'application/pdf';
      case 'doc':
        return 'application/msword';
      case 'docx':
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      case 'png':
        return 'image/png';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      default:
        return 'application/octet-stream';
    }
  }
}
