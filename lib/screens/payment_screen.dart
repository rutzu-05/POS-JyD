import 'package:flutter/material.dart';
import '../models/order_model.dart';
import '../services/order_service.dart';

class PaymentScreen extends StatelessWidget {
  const PaymentScreen({super.key});

  // Función para mostrar el detalle de la cuenta y cobrar
  void _showPaymentDialog(BuildContext context, OrderModel order, OrderService service) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Mesa ${order.tableNumber}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Resumen de consumo:', style: TextStyle(fontWeight: FontWeight.bold)),
            const Divider(),
            ...order.items.map((item) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 2.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${item.quantity}x ${item.name}'),
                  Text('S/ ${(item.priceAtMoment * item.quantity).toStringAsFixed(2)}'),
                ],
              ),
            )),
            const Divider(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('TOTAL:', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                Text('S/ ${order.totalPrice.toStringAsFixed(2)}', 
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.green)),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.attach_money),
            label: const Text('COBRAR Y CERRAR'),
            onPressed: () {
              service.payOrder(order.id); // <--- Marcamos como PAGADO
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('¡Venta registrada! 💰')),
              );
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final OrderService orderService = OrderService();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Caja / Cuentas 💸'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<List<OrderModel>>(
        stream: orderService.getUnpaidOrders(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

          final orders = snapshot.data!;

          if (orders.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.savings, size: 80, color: Colors.green),
                  SizedBox(height: 20),
                  Text('No hay cuentas pendientes por cobrar', style: TextStyle(color: Colors.grey)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(10),
            itemCount: orders.length,
            itemBuilder: (context, index) {
              final order = orders[index];
              return Card(
                elevation: 3,
                margin: const EdgeInsets.symmetric(vertical: 5),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.green[100],
                    child: Text('${order.tableNumber}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                  ),
                  title: Text('Mesa ${order.tableNumber} - Mozo: ${order.waiterName}'),
                  subtitle: Text('${order.items.length} items • Estado: ${order.status.toUpperCase()}'),
                  trailing: Text(
                    'S/ ${order.totalPrice.toStringAsFixed(2)}',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black),
                  ),
                  onTap: () => _showPaymentDialog(context, order, orderService),
                ),
              );
            },
          );
        },
      ),
    );
  }
}