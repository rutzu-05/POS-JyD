import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class SettingsService {
  final CollectionReference _settingsRef = FirebaseFirestore.instance.collection('settings');

  // Obtener configuración (si no existe, devuelve valores por defecto)
  Future<Map<String, dynamic>> getSettings() async {
    try {
      DocumentSnapshot doc = await _settingsRef.doc('general').get();
      if (doc.exists) {
        return doc.data() as Map<String, dynamic>;
      } else {
        // Valores por defecto
        return {'tableCount': 15};
      }
    } catch (e) {
      debugPrint(e.toString());
      return {'tableCount': 15};
    }
  }

  // Actualizar configuración
  Future<void> updateSettings(Map<String, dynamic> newSettings) async {
    await _settingsRef.doc('general').set(newSettings, SetOptions(merge: true));
  }
}
