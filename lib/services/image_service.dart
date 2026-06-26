
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart';

class ImageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _picker = ImagePicker();

  // Seleccionar imagen de la galería
  Future<XFile?> pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );
      return image;
    } catch (e) {
      debugPrint('Error picking image: $e');
      return null;
    }
  }

  // Subir imagen a Firebase Storage y obtener URL
  Future<String> uploadImage(XFile image) async {
    try {
      String fileName = 'products/${DateTime.now().millisecondsSinceEpoch}_${image.name}';
      Reference ref = _storage.ref().child(fileName);
      
      UploadTask uploadTask;
      
      if (kIsWeb) {
        Uint8List data = await image.readAsBytes();
        uploadTask = ref.putData(data, SettableMetadata(contentType: 'image/jpeg'));
      } else {
        Uint8List data = await image.readAsBytes(); 
        uploadTask = ref.putData(data, SettableMetadata(contentType: 'image/jpeg'));
      }

      TaskSnapshot snapshot = await uploadTask;
      String downloadUrl = await snapshot.ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      debugPrint('Error uploading image: $e');
      throw e; // Rethrow to handle in UI
    }
  }
}
