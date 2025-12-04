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

  // 2. Verificar PIN
  Future<bool> verifyPin(String userId, String inputPin) async {
    try {
      DocumentSnapshot doc = await _usersRef.doc(userId).get();
      if (!doc.exists) return false;
      String realPin = (doc.data() as Map<String, dynamic>)['pin'].toString();
      return realPin == inputPin;
    } catch (e) {
      debugPrint(e.toString());
      return false;
    }
  }

  // 3. Crear Primer Admin (Emergencia)
  Future<void> createFirstAdmin() async {
    var snapshot = await _usersRef.limit(1).get();
    if (snapshot.docs.isEmpty) {
      await _usersRef.add({
        'name': 'Admin Jefe',
        'email': 'admin@restaurante.com',
        'role': 'admin',
        'pin': '1234',
        'isActive': true,
        'permissions': ['take_order', 'kitchen', 'reports', 'employees', 'menu', 'payment'], // Permisos full
      });
    }
  }

  // 4. NUEVO: Contratar gente
  Future<void> addEmployee(UserModel user) async {
    await _usersRef.add(user.toMap());
  }
  
  // 5. NUEVO: Despedir gente
  Future<void> deleteEmployee(String id) async {
    await _usersRef.doc(id).delete();
  }

  // 6. EDITAR EMPLEADO (Faltaba esto)
  Future<void> updateEmployee(UserModel user) async {
    await _usersRef.doc(user.id).update(user.toMap());
  }

}