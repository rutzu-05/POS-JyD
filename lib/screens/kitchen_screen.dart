import 'dart:async'; // <--- IMPORTANTE PARA EL RELOJ
import 'package:flutter/material.dart';
import '../models/order_model.dart';
import '../services/order_service.dart';

class KitchenScreen extends StatelessWidget {
  const KitchenScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final OrderService orderService = OrderService();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cocina - Pedidos Pendientes 👨‍🍳', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: theme.primaryColor, // Use theme primary color
        foregroundColor: Colors.white,
      ),
      // Remove hardcoded backgroundColor to use theme's scaffoldBackgroundColor
      body: StreamBuilder<List<OrderModel>>(
        stream: orderService.getKitchenOrders(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}', style: const TextStyle(color: Colors.red)));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          
          final orders = snapshot.data!;

          if (orders.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle_outline, size: 100, color: Colors.green[300]),
                  const SizedBox(height: 20),
                  Text('Todo tranquilo por ahora...', style: TextStyle(fontSize: 20, color: theme.textTheme.bodyMedium?.color)),
                ],
              ),
            );
          }

          return LayoutBuilder(
            builder: (context, constraints) {
              // UMBRAL SUBIDO A 1100px: Esto asegura que celulares y tablets verticales
              // se vean siempre en 1 sola columna ancha.
              if (constraints.maxWidth < 1100) {
                return ListView.separated(
                  padding: const EdgeInsets.all(10),
                  itemCount: orders.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    return _OrderCard(
                      order: orders[index],
                      orderService: orderService,
                    );
                  },
                );
              } 
              // MODO PC PANTALLA GRANDE (>= 1100px)
              else {
                final int columns = constraints.maxWidth > 1400 ? 3 : 2;
                const double spacing = 10.0;
                const double padding = 10.0;
                final double totalAvailableWidth = constraints.maxWidth - (padding * 2);
                final double totalSpacing = (columns - 1) * spacing;
                final double cardWidth = (totalAvailableWidth - totalSpacing) / columns;

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(padding),
                  child: Wrap(
                    spacing: spacing,
                    runSpacing: spacing,
                    children: orders.map((order) {
                      return SizedBox(
                        width: cardWidth,
                        child: _OrderCard(
                          order: order,
                          orderService: orderService,
                        ),
                      );
                    }).toList(),
                  ),
                );
              }
            },
          );
        },
      ),
    );
  }
}

// --- TARJETA INTELIGENTE CON RELOJ INTERNO ---
class _OrderCard extends StatefulWidget {
  final OrderModel order;
  final OrderService orderService;

  const _OrderCard({
    required this.order,
    required this.orderService,
  });

  @override
  State<_OrderCard> createState() => _OrderCardState();
}

class _OrderCardState extends State<_OrderCard> {
  late Timer _timer;
  
  // Texto dinámico del tiempo
  String _timeText = "";

  @override
  void initState() {
    super.initState();
    _updateTime(); // Calcular la primera vez
    // Crear un reloj que se ejecute cada 30 segundos para actualizar el texto
    _timer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (mounted) {
        _updateTime();
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel(); // Apagar el reloj si la tarjeta desaparece (memoria)
    super.dispose();
  }

  void _updateTime() {
    setState(() {
      final diff = DateTime.now().difference(widget.order.timestamp);
      if (diff.inMinutes < 1) {
        _timeText = "Ahora";
      } else {
        _timeText = "Hace ${diff.inMinutes} min";
      }
    });
  }

  String _formatTime(DateTime time) {
    return "${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}";
  }

  @override
  Widget build(BuildContext context) {
    // Si lleva más de 15 minutos, borde rojo
    final isLate = DateTime.now().difference(widget.order.timestamp).inMinutes > 15;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Card(
      elevation: 4,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: isLate ? const BorderSide(color: Colors.red, width: 3) : BorderSide.none,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ENCABEZADO
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              // Adjust header colors for dark mode
              color: isLate 
                ? (isDark ? Colors.red[900] : Colors.red[100]) 
                : (isDark ? Colors.yellow[900] : Colors.yellow[100]),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'MESA ${widget.order.tableNumber}', 
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: isDark ? Colors.white : Colors.black),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(_formatTime(widget.order.timestamp), style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black)),
                    // AQUÍ USAMOS EL TEXTO DINÁMICO QUE SE ACTUALIZA SOLO
                    Text(_timeText, style: TextStyle(fontSize: 12, color: isDark ? Colors.redAccent : Colors.red)),
                  ],
                )
              ],
            ),
          ),
          
          // LISTA DE PLATOS
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              children: [
                for (var i = 0; i < widget.order.items.length; i++) ...[
                  if (i > 0) const Divider(),
                  _buildOrderItem(widget.order.items[i], isDark),
                ],
              ],
            ),
          ),

          // BOTÓN
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: SizedBox(
              width: double.infinity,
              height: 45,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  elevation: 0,
                ),
                icon: const Icon(Icons.check),
                label: const Text('LISTO PARA SERVIR', style: TextStyle(fontWeight: FontWeight.bold)),
                onPressed: () {
                  widget.orderService.updateStatus(widget.order.id, 'ready');
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderItem(OrderItem item, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: isDark ? Colors.white24 : Colors.black, borderRadius: BorderRadius.circular(5)),
              child: Text('${item.quantity}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(item.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        if (item.notes.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 38, top: 5),
            child: Text(
              item.notes,
              style: TextStyle(color: isDark ? Colors.redAccent : Colors.red[800], fontStyle: FontStyle.italic, fontWeight: FontWeight.w600, fontSize: 15),
            ),
          ),
      ],
    );
  }
}