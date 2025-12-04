import 'package:flutter/material.dart';
import '../../models/modifier_model.dart';
import '../../services/modifier_service.dart';

class ModifierGroupsScreen extends StatefulWidget {
  const ModifierGroupsScreen({super.key});

  @override
  State<ModifierGroupsScreen> createState() => _ModifierGroupsScreenState();
}

class _ModifierGroupsScreenState extends State<ModifierGroupsScreen> {
  final ModifierService _service = ModifierService();

  // FORMULARIO DE EDICIÓN
  void _showEditDialog({ModifierGroup? group}) {
    final nameCtrl = TextEditingController(text: group?.name ?? '');
    
    // Si es nuevo, pedimos mínimo 1 selección. Si editamos, usamos lo que tenga.
    int minSel = group?.minSelection ?? 1;
    int maxSel = group?.maxSelection ?? 1;

    // Lista mutable de opciones (Para agregar/quitar renglones)
    // Si es nuevo, empezamos con una opción vacía para que no se vea pelado
    List<ModifierOption> tempOptions = group != null 
        ? List.from(group.options) 
        : [ModifierOption(name: '', price: 0)];

    showDialog(
      context: context,
      barrierDismissible: false, // Obligar a guardar o cancelar
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: Text(group == null ? 'Nuevo Grupo' : 'Editar Grupo'),
              content: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // 1. NOMBRE DEL GRUPO
                      TextField(
                        controller: nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Nombre del Grupo',
                          hintText: 'Ej: Término de Carne, Salsas',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 15),

                      // 2. REGLAS (Mínimo y Máximo)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          Column(
                            children: [
                              const Text('Mínimo'),
                              DropdownButton<int>(
                                value: minSel,
                                items: [0, 1, 2, 3].map((e) => DropdownMenuItem(value: e, child: Text('$e'))).toList(),
                                onChanged: (val) => setStateDialog(() => minSel = val!),
                              ),
                            ],
                          ),
                          Column(
                            children: [
                              const Text('Máximo'),
                              DropdownButton<int>(
                                value: maxSel,
                                items: [1, 2, 3, 4, 5, 10].map((e) => DropdownMenuItem(value: e, child: Text('$e'))).toList(),
                                onChanged: (val) => setStateDialog(() => maxSel = val!),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const Divider(),
                      const Text('Opciones', style: TextStyle(fontWeight: FontWeight.bold)),
                      
                      // 3. LISTA DINÁMICA DE OPCIONES
                      ...tempOptions.asMap().entries.map((entry) {
                        int idx = entry.key;
                        ModifierOption opt = entry.value;
                        return Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: TextFormField(
                                initialValue: opt.name,
                                decoration: const InputDecoration(labelText: 'Nombre'),
                                onChanged: (val) {
                                  tempOptions[idx] = ModifierOption(name: val, price: tempOptions[idx].price);
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 1,
                              child: TextFormField(
                                initialValue: opt.price.toString(),
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(labelText: 'Precio +', prefixText: 'S/ '),
                                onChanged: (val) {
                                  double p = double.tryParse(val) ?? 0;
                                  tempOptions[idx] = ModifierOption(name: tempOptions[idx].name, price: p);
                                },
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close, color: Colors.red),
                              onPressed: () {
                                setStateDialog(() => tempOptions.removeAt(idx));
                              },
                            )
                          ],
                        );
                      }), // .toList() no es necesario con el spread operator (...)

                      TextButton.icon(
                        onPressed: () {
                          setStateDialog(() => tempOptions.add(ModifierOption(name: '', price: 0)));
                        },
                        icon: const Icon(Icons.add),
                        label: const Text('Agregar otra opción'),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
                ElevatedButton(
                  onPressed: () {
                    // Validar que tenga nombre y opciones
                    if (nameCtrl.text.isNotEmpty && tempOptions.isNotEmpty) {
                      _service.saveGroup(ModifierGroup(
                        id: group?.id ?? '', // Si es null, ID vacío (Firebase lo crea)
                        name: nameCtrl.text,
                        minSelection: minSel,
                        maxSelection: maxSel,
                        options: tempOptions.where((o) => o.name.isNotEmpty).toList(), // Limpiar vacíos
                      ));
                      Navigator.pop(context);
                    }
                  },
                  child: const Text('GUARDAR'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Grupos de Modificadores')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showEditDialog(),
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<List<ModifierGroup>>(
        stream: _service.getGroups(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final groups = snapshot.data!;

          if (groups.isEmpty) return const Center(child: Text('No hay grupos creados.'));

          return ListView.builder(
            itemCount: groups.length,
            itemBuilder: (context, index) {
              final grp = groups[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                child: ListTile(
                  title: Text(grp.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('${grp.options.length} opciones (Min: ${grp.minSelection}, Max: ${grp.maxSelection})'),
                  trailing: IconButton(
                    icon: const Icon(Icons.edit, color: Colors.blue),
                    onPressed: () => _showEditDialog(group: grp),
                  ),
                  onLongPress: () => _service.deleteGroup(grp.id), // Borrar con pulsación larga
                ),
              );
            },
          );
        },
      ),
    );
  }
}