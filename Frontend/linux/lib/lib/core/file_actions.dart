import '../models/utilisateur.dart';
import 'file_actions_io.dart' if (dart.library.html) 'file_actions_web.dart' as impl;

class FileActions {
  static Future<ProfileDocument?> pickDocument() => impl.FileActions.pickDocument();

  static Future<void> open(ProfileDocument doc) => impl.FileActions.open(doc);

  static Future<void> download(ProfileDocument doc) => impl.FileActions.download(doc);
}
