import 'package:flutter/material.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';

class EmployeesScreen extends StatefulWidget {
  final UserModel currentUser;

  const EmployeesScreen({super.key, required this.currentUser});

  @override
  State<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends State<EmployeesScreen> {
  final AuthService _authService = AuthService();

  // Controladores para el formulario
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _pinCtrl = TextEditingController();
  String _selectedRole = 'mozo'; // Rol por defecto
  
  // Permisos disponibles
  final Map<String, String> _availablePermissions = {
    'take_order': 'Tomar Pedidos',
    'kitchen': 'Pantalla Cocina',
    'reports': 'Reportes y Ventas',
    'employees': 'Gestionar Personal',
    'menu': 'Editar Menú',
    'payment': 'Caja y Cuentas',
  };
  List<String> _selectedPermissions = [];

  // Función para mostrar diálogo (Crear o Editar)
  void _showEmployeeDialog({UserModel? userToEdit}) {
    bool isEditing = userToEdit != null;
    bool isSelf = isEditing && userToEdit.id == widget.currentUser.id;
    bool isAdmin = widget.currentUser.role == 'admin';

    // Restricción: Solo admin puede editar a otros. Usuario solo a sí mismo.
    if (isEditing && !isSelf && !isAdmin) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No tienes permiso para editar a otros usuarios.')));
      return;
    }
    
    // Inicializar valores
    if (isEditing) {
      _nameCtrl.text = userToEdit.name;
      _pinCtrl.text = userToEdit.pin ?? '';
      _selectedRole = userToEdit.role;
      _selectedPermissions = List.from(userToEdit.permissions);
    } else {
      _nameCtrl.clear();
      _pinCtrl.clear();
      _selectedRole = 'mozo';
      _selectedPermissions = ['take_order'];
    }

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) {
          return AlertDialog(
            title: Text(isEditing ? 'Editar Empleado' : 'Nuevo Empleado'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _nameCtrl,
                    style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color),
                    decoration: InputDecoration(
                      labelText: 'Nombre',
                      labelStyle: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color),
                      icon: Icon(Icons.person, color: Theme.of(context).iconTheme.color),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _pinCtrl,
                    keyboardType: TextInputType.number,
                    maxLength: 4,
                    style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color),
                    decoration: InputDecoration(
                      labelText: 'PIN (4 dígitos)',
                      labelStyle: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color),
                      icon: Icon(Icons.lock, color: Theme.of(context).iconTheme.color),
                      counterStyle: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color),
                    ),
                  ),
                  const SizedBox(height: 10),
                  
                  // Solo admin puede cambiar roles y permisos
                  if (isAdmin) ...[
                    DropdownButtonFormField<String>(
                      value: _selectedRole,
                      dropdownColor: Theme.of(context).cardColor,
                      style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color),
                      items: [
                        DropdownMenuItem(value: 'admin', child: Text('Administrador', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color))),
                        DropdownMenuItem(value: 'mozo', child: Text('Mozo', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color))),
                        DropdownMenuItem(value: 'cocina', child: Text('Cocinero', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color))),
                        DropdownMenuItem(value: 'caja', child: Text('Cajero', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color))),
                      ],
                      onChanged: (val) {
                        setStateDialog(() {
                          _selectedRole = val!;
                          if (!isEditing) {
                             if (_selectedRole == 'admin') {
                              _selectedPermissions = _availablePermissions.keys.toList();
                            } else if (_selectedRole == 'cocina') {
                              _selectedPermissions = ['kitchen'];
                            } else if (_selectedRole == 'caja') {
                              _selectedPermissions = ['payment', 'reports'];
                            } else {
                              _selectedPermissions = ['take_order'];
                            }
                          }
                        });
                      },
                      decoration: InputDecoration(
                        labelText: 'Rol',
                        labelStyle: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color),
                        icon: Icon(Icons.badge, color: Theme.of(context).iconTheme.color),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text("Permisos de Acceso:", style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).textTheme.bodyLarge?.color)),
                    Divider(color: Theme.of(context).dividerColor),
                    ..._availablePermissions.entries.map((entry) {
                      return CheckboxListTile(
                        title: Text(entry.value, style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color)),
                        value: _selectedPermissions.contains(entry.key),
                        dense: true,
                        activeColor: Theme.of(context).primaryColor,
                        checkColor: Colors.white,
                        onChanged: (bool? value) {
                          setStateDialog(() {
                            if (value == true) {
                              _selectedPermissions.add(entry.key);
                            } else {
                              _selectedPermissions.remove(entry.key);
                            }
                          });
                        },
                      );
                    }),
                  ] else ...[
                    // Si no es admin, solo ve su rol y permisos (read-only)
                    Text('Rol: $_selectedRole', style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    const Text('Permisos: Contacta al administrador para cambios.', style: TextStyle(color: Colors.grey, fontSize: 12)),
                  ]
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
              ElevatedButton(
                onPressed: () async {
                  bool isValidPin = (!isEditing && _pinCtrl.text.length == 4) || 
                                    (isEditing && (_pinCtrl.text.isEmpty || _pinCtrl.text.length == 4));
                  
                  if (_nameCtrl.text.isNotEmpty && isValidPin) {
                    final newUser = UserModel(
                      id: isEditing ? userToEdit.id : '', 
                      name: _nameCtrl.text,
                      email: '', 
                      role: _selectedRole,
                      pin: _pinCtrl.text.isNotEmpty ? _pinCtrl.text : null,
                      isActive: true,
                      permissions: _selectedPermissions,
                    );
                    
                    if (isEditing) {
                      await _authService.updateEmployee(newUser); 
                    } else {
                      await _authService.addEmployee(newUser);
                    }
                    
                    Navigator.pop(context); 
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(isEditing ? '¡Empleado actualizado!' : '¡Empleado creado!')));
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Por favor, ingresa un nombre y un PIN válido de 4 dígitos.'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                },
                child: const Text('GUARDAR'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isAdmin = widget.currentUser.role == 'admin';

    return Scaffold(
      appBar: AppBar(title: const Text('Gestión de Personal')),
      floatingActionButton: isAdmin ? FloatingActionButton(
        onPressed: () => _showEmployeeDialog(),
        child: const Icon(Icons.add),
      ) : null,
      body: StreamBuilder<List<UserModel>>(
        stream: _authService.getEmployees(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          var employees = snapshot.data!;

          // ORDENAR: Current user primero
          employees.sort((a, b) {
            if (a.id == widget.currentUser.id) return -1;
            if (b.id == widget.currentUser.id) return 1;
            return a.name.compareTo(b.name);
          });

          return ListView.builder(
            itemCount: employees.length,
            itemBuilder: (context, index) {
              final emp = employees[index];
              bool isSelf = emp.id == widget.currentUser.id;
              
              // Si NO es admin y NO es self, no mostramos botón de editar.
              // Si ES admin, puede editar a todos.
              // Si ES self, puede editarse a sí mismo.
              bool canEdit = isAdmin || isSelf;
              
              // Eliminar: Solo admin puede eliminar, y NO a sí mismo.
              bool canDelete = isAdmin && !isSelf;

              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: _getColorRole(emp.role),
                  child: Text(emp.name[0].toUpperCase()),
                ),
                title: Text(
                  emp.name + (isSelf ? ' (Tú)' : ''),
                  style: isSelf ? const TextStyle(fontWeight: FontWeight.bold, color: Colors.green) : null,
                ),
                subtitle: Text('Rol: ${emp.role.toUpperCase()} | Permisos: ${emp.permissions.length}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (canEdit)
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue),
                        onPressed: () => _showEmployeeDialog(userToEdit: emp),
                      ),
                    if (canDelete) 
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _authService.deleteEmployee(emp.id),
                      ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Color _getColorRole(String role) {
    switch (role) {
      case 'admin': return Colors.purple;
      case 'mozo': return Colors.blue;
      case 'cocina': return Colors.red;
      default: return Colors.grey;
    }
  }
}