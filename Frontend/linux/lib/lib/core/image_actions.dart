import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';

class ImageActions {
  static final ImagePicker _picker = ImagePicker();

  static Future<Uint8List?> pickAvatarBytes() async {
    final XFile? file = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (file == null) return null;
    return file.readAsBytes();
  }
}
