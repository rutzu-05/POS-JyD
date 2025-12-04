import 'package:cloud_firestore/cloud_firestore.dart';

// CLASE PEQUEÑA: Representa cada plato dentro de la orden
class OrderItem {
  final String productId;
  final String name;
  final double priceAtMoment; // El precio que tenía CUANDO SE PIDIÓ
  final int quantity;
  final String notes; // "Sin cebolla", "Bien cocido"

  OrderItem({
    required this.productId,
    required this.name,
    required this.priceAtMoment,
    required this.quantity,
    required this.notes,
  });

  Map<String, dynamic> toMap() {
    return {
      'productId': productId,
      'name': name,
      'priceAtMoment': priceAtMoment,
      'quantity': quantity,
      'notes': notes,
    };
  }

  factory OrderItem.fromMap(Map<String, dynamic> map) {
    return OrderItem(
      productId: map['productId'] ?? '',
      name: map['name'] ?? '',
      priceAtMoment: (map['priceAtMoment'] ?? 0).toDouble(),
      quantity: map['quantity'] ?? 1,
      notes: map['notes'] ?? '',
    );
  }
}

// CLASE GRANDE: La Orden completa
class OrderModel {
  final String id;
  final int tableNumber;
  final String waiterName; // Nombre del mozo (para no buscar por ID cada vez)
  final String status; // 'pending' (cocina), 'ready' (para llevar), 'completed' (comido), 'paid' (pagado)
  final double totalPrice;
  final DateTime timestamp;
  final List<OrderItem> items;

  OrderModel({
    required this.id,
    required this.tableNumber,
    required this.waiterName,
    required this.status,
    required this.totalPrice,
    required this.timestamp,
    required this.items,
  });

  Map<String, dynamic> toMap() {
    return {
      'tableNumber': tableNumber,
      'waiterName': waiterName,
      'status': status,
      'totalPrice': totalPrice,
      'timestamp': Timestamp.fromDate(timestamp), // Firebase usa Timestamp
      'items': items.map((x) => x.toMap()).toList(), // Convertimos la lista de objetos a lista de mapas
    };
  }

  factory OrderModel.fromMap(Map<String, dynamic> map, String id) {
    return OrderModel(
      id: id,
      tableNumber: map['tableNumber'] ?? 0,
      waiterName: map['waiterName'] ?? 'Desconocido',
      status: map['status'] ?? 'pending',
      totalPrice: (map['totalPrice'] ?? 0).toDouble(),
      timestamp: (map['timestamp'] as Timestamp).toDate(),
      items: List<OrderItem>.from(
        (map['items'] ?? []).map((x) => OrderItem.fromMap(x)),
      ),
    );
  }
}