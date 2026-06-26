import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/product_model.dart';

class MenuService {
  final CollectionReference _menuRef = FirebaseFirestore.instance.collection('menu_items');

  // 1. Ver la carta (Stream en tiempo real)
  Stream<List<ProductModel>> getMenu() {
    return _menuRef.orderBy('category').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return ProductModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }).toList();
    });
  }

  // Versión optimizada (Future/Lectura única) para la carta
  Future<List<ProductModel>> getMenuOnce() async {
    QuerySnapshot snapshot = await _menuRef.orderBy('category').get();
    return snapshot.docs.map((doc) {
      return ProductModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
    }).toList();
  }

  // 2. Agregar plato nuevo
  Future<void> addProduct(ProductModel product) async {
    await _menuRef.add(product.toMap());
  }

  // 3. Editar plato (Cambiar precio o corregir nombre)
  Future<void> updateProduct(ProductModel product) async {
    await _menuRef.doc(product.id).update(product.toMap());
  }
  
  // 4. Activar/Desactivar plato (El famoso "86" en cocina)
  Future<void> toggleAvailability(String id, bool currentStatus) async {
    await _menuRef.doc(id).update({'isAvailable': !currentStatus});
  }

  // 5. Borrar plato (Solo si te equivocaste feo)
  Future<void> deleteProduct(String id) async {
    await _menuRef.doc(id).delete();
  }

  // 6. Guardar plato (Agregar o Editar)
  Future<void> saveProduct(ProductModel product) async {
    if (product.id.isEmpty) {
      await _menuRef.add(product.toMap());
    } else {
      await _menuRef.doc(product.id).update(product.toMap());
    }
  }
}