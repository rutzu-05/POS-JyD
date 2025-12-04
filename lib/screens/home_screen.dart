import 'package:flutter/material.dart';
import 'package:restaurante/screens/admin/edit_menu_screen.dart';
import 'package:restaurante/screens/admin/reports_screen.dart';
import '../models/user_model.dart';
import 'admin/employees_screen.dart';
import 'take_order_screen.dart';
import 'kitchen_screen.dart';
import 'payment_screen.dart';
import 'settings_screen.dart';
import 'login_screen.dart';

class HomeScreen extends StatelessWidget {
  final UserModel currentUser;

  const HomeScreen({super.key, required this.currentUser});

  @override
  Widget build(BuildContext context) {
    // Detectamos el ancho de la pantalla
    double screenWidth = MediaQuery.of(context).size.width;
    // Si es mayor a 800px (PC/Tablet), usamos 4 columnas. Si no, 2.
    int columns = screenWidth > 800 ? 4 : 2;
    
    // Si el usuario es admin, tiene acceso a todo (por si acaso no tiene permisos seteados)
    bool isAdmin = currentUser.role == 'admin';
    List<String> perms = currentUser.permissions;

    return Scaffold(
      appBar: AppBar(
        title: Text('Hola, ${currentUser.name}'),
        actions: [
          // BOTÓN DE CONFIGURACIÓN
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Configuración',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => SettingsScreen(currentUser: currentUser)),
              );
            },
          ),
          // BOTÓN DE GESTIÓN DE PERSONAL
          if (isAdmin || perms.contains('employees'))
            IconButton(
              icon: const Icon(Icons.people),
              tooltip: 'Gestionar Personal',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => EmployeesScreen(currentUser: currentUser)),
                );
              },
            ),
            
          // Botón de Salir
          IconButton(
            icon: const Icon(Icons.exit_to_app),
            onPressed: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => const LoginScreen()),
                (route) => false,
              );
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            const Text(
              '¿Qué vamos a hacer hoy?',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
           Expanded(
              child: GridView.count(
                crossAxisCount: columns,
                crossAxisSpacing: 20,
                mainAxisSpacing: 20,
                childAspectRatio: screenWidth > 800 ? 1.5 : 0.9, 
                children: [
                  // 1. BOTÓN DE TOMAR ORDEN
                  if (isAdmin || perms.contains('take_order'))
                    _MenuCard(
                      title: 'Tomar Orden',
                      icon: Icons.restaurant_menu,
                      color: Colors.blue,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => TakeOrderScreen(currentUser: currentUser),
                          ),
                        );
                      },
                    ),

                  // 2. BOTÓN DE COCINA
                  if (isAdmin || perms.contains('kitchen'))
                    _MenuCard(
                      title: 'Cocina',
                      icon: Icons.soup_kitchen,
                      color: Colors.redAccent,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const KitchenScreen()),
                        );
                      },
                    ),

                  // 3. BOTÓN DE CUENTAS (Caja)
                  if (isAdmin || perms.contains('payment'))
                    _MenuCard(
                      title: 'Cuentas / Caja',
                      icon: Icons.attach_money,
                      color: Colors.green,
                      onTap: () {
                         Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const PaymentScreen()),
                        );
                      },
                    ),

                  // 4. BOTÓN DE EDITOR DE CARTA
                  if (isAdmin || perms.contains('menu'))
                    _MenuCard(
                      title: 'Editar',
                      icon: Icons.edit_note,
                      color: Colors.orange,
                      onTap: () {
                         Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const EditMenuScreen()),
                        );
                      },
                    ),
                    
                  // 5. BOTÓN DE HISTORIAL / REPORTES
                  if (isAdmin || perms.contains('reports'))
                    _MenuCard(
                      title: isAdmin ? 'Reportes' : 'Historial',
                      icon: Icons.receipt_long,
                      color: Colors.purple,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const ReportsScreen()),
                        );
                      },
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Un widget pequeño para no repetir código en los botones
class _MenuCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _MenuCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      color: Theme.of(context).cardColor,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 30,
              backgroundColor: color.withAlpha(51),
              child: Icon(icon, size: 30, color: color),
            ),
            const SizedBox(height: 15),
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}