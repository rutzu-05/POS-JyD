import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/order_model.dart';

class OrderService {
  final CollectionReference _ordersRef = FirebaseFirestore.instance.collection('orders');

  // 1. Enviar orden a Cocina (Crear)
  Future<void> sendOrder(OrderModel order) async {
    await _ordersRef.add(order.toMap());
  }

  // 2. Escuchar pedidos pendientes (Para la pantalla del COCINERO)
  Stream<List<OrderModel>> getKitchenOrders() {
    return _ordersRef
        .where('status', whereIn: ['pending', 'cooking'])
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            return OrderModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
          }).toList();
        });
  }
  
  // 3. Cambiar estado (Ej: De 'pending' a 'ready')
  Future<void> updateStatus(String orderId, String newStatus) async {
    await _ordersRef.doc(orderId).update({'status': newStatus});
  }

  // 4. Traer todo lo que falta cobrar (Caja)
  Stream<List<OrderModel>> getUnpaidOrders() {
    return _ordersRef
        .where('status', isNotEqualTo: 'paid')
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            return OrderModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
          }).toList();
        });
  }

  // 5. Pagar la cuenta (Cerrar mesa)
  Future<void> payOrder(String orderId) async {
    await _ordersRef.doc(orderId).update({
      'status': 'paid',
      'paidAt': FieldValue.serverTimestamp(),
    });
  }

  // 6. NUEVO (ESTE ES EL QUE TE FALTABA): Reportes
  Stream<List<OrderModel>> getPaidOrders() {
    return _ordersRef
        .where('status', isEqualTo: 'paid') // Solo lo cobrado
        .snapshots()
        .map((snapshot) {
          final orders = snapshot.docs.map((doc) {
            return OrderModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
          }).toList();
          
          // Ordenamos manualmente por fecha (más reciente primero)
          orders.sort((a, b) => b.timestamp.compareTo(a.timestamp));
          return orders;
        });
  }

  // Versión optimizada (Future/Lectura única) para la pantalla de Reportes
  Future<List<OrderModel>> getPaidOrdersOnce() async {
    QuerySnapshot snapshot = await _ordersRef
        .where('status', isEqualTo: 'paid')
        .get();
    
    final orders = snapshot.docs.map((doc) {
      return OrderModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
    }).toList();
    
    orders.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return orders;
  }

  // 7. Obtener todas las órdenes (para reportes avanzados)
  Stream<List<OrderModel>> getAllOrders() {
    return _ordersRef
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            return OrderModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
          }).toList();
        });
  }

  // Versión optimizada (Future/Lectura única) para reportes avanzados
  Future<List<OrderModel>> getAllOrdersOnce() async {
    QuerySnapshot snapshot = await _ordersRef
        .orderBy('timestamp', descending: true)
        .get();
    
    return snapshot.docs.map((doc) {
      return OrderModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
    }).toList();
  }
}