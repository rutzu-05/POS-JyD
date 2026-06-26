import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/user_model.dart';

class AuthService {
  // Referencia directa a la colección 'users'
  final CollectionReference _usersRef = FirebaseFirestore.instance.collection('users');

  // 1. Obtener lista de empleados
  Stream<List<UserModel>> getEmployees() {
    return _usersRef.where('isActive', isEqualTo: true).snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return UserModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }).toList();
    });
  }

  // 2. Verificar PIN (Usando existencia del documento con ID igual al PIN en subcolección privada)
  Future<bool> verifyPin(String userId, String inputPin) async {
    try {
      DocumentSnapshot doc = await _usersRef
          .doc(userId)
          .collection('private')
          .doc(inputPin)
          .get();
      return doc.exists;
    } catch (e) {
      debugPrint("Error al verificar PIN: $e");
      return false;
    }
  }

  // 3. Crear Primer Admin (Emergencia) - Guardando el PIN de forma segura
  Future<void> createFirstAdmin() async {
    var snapshot = await _usersRef.limit(1).get();
    if (snapshot.docs.isEmpty) {
      DocumentReference docRef = await _usersRef.add({
        'name': 'Admin Jefe',
        'email': 'admin@restaurante.com',
        'role': 'admin',
        'isActive': true,
        'permissions': ['take_order', 'kitchen', 'reports', 'employees', 'menu', 'payment'], // Permisos full
      });
      
      // Guardar PIN en subcolección privada (el ID del documento es el PIN)
      await _usersRef.doc(docRef.id).collection('private').doc('1234').set({
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  // 4. NUEVO: Contratar gente
  Future<void> addEmployee(UserModel user) async {
    DocumentReference docRef = await _usersRef.add(user.toMap());
    if (user.pin != null && user.pin!.length == 4) {
      await _usersRef.doc(docRef.id).collection('private').doc(user.pin!).set({
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }
  
  // 5. NUEVO: Despedir gente
  Future<void> deleteEmployee(String id) async {
    await _usersRef.doc(id).delete();
  }

  // 6. EDITAR EMPLEADO
  Future<void> updateEmployee(UserModel user) async {
    await _usersRef.doc(user.id).update(user.toMap());
    if (user.pin != null && user.pin!.length == 4) {
      await _usersRef.doc(user.id).collection('private').doc(user.pin!).set({
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

}