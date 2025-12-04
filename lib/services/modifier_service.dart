import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/modifier_model.dart';

class ModifierService {
  final CollectionReference _groupsRef = FirebaseFirestore.instance.collection('modifier_groups');

  // 1. Obtener todos los grupos (Para la lista de Admin)
  Stream<List<ModifierGroup>> getGroups() {
    return _groupsRef.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return ModifierGroup.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }).toList();
    });
  }

  // 2. Crear o Guardar
  Future<void> saveGroup(ModifierGroup group) async {
    if (group.id.isEmpty) {
      await _groupsRef.add(group.toMap());
    } else {
      await _groupsRef.doc(group.id).update(group.toMap());
    }
  }

  // 3. Borrar
  Future<void> deleteGroup(String id) async {
    await _groupsRef.doc(id).delete();
  }

  // 4. NUEVO (ESTO ES LO QUE TE FALTA): Obtener grupos por lista de IDs
  // Sirve para cargar rápido las opciones en la toma de pedidos
  Future<List<ModifierGroup>> getGroupsByIds(List<String> ids) async {
    if (ids.isEmpty) return [];
    
    // Traemos todo el snapshot (para prototipo está bien)
    final snapshot = await _groupsRef.get();
    final allGroups = snapshot.docs.map((doc) {
      return ModifierGroup.fromMap(doc.data() as Map<String, dynamic>, doc.id);
    }).toList();

    // Filtramos solo los que pidió el plato
    return allGroups.where((g) => ids.contains(g.id)).toList();
  }
}