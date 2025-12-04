import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/product_model.dart';
import '../../models/modifier_model.dart';
import '../../services/menu_service.dart';
import '../../services/modifier_service.dart';
import '../../services/settings_service.dart';
import '../../services/combo_service.dart';

class EditMenuScreen extends StatefulWidget {
  const EditMenuScreen({super.key});

  @override
  State<EditMenuScreen> createState() => _EditMenuScreenState();
}

class _EditMenuScreenState extends State<EditMenuScreen> with SingleTickerProviderStateMixin {
  final MenuService _menuService = MenuService();
  final ModifierService _modifierService = ModifierService();
  final SettingsService _settingsService = SettingsService();
  final ComboService _comboService = ComboService();

  late TabController _tabController;
  final TextEditingController _tableCountCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadSettings();
  }

  void _loadSettings() async {
    final settings = await _settingsService.getSettings();
    if (mounted) {
      setState(() {
        _tableCountCtrl.text = (settings['tableCount'] ?? 15).toString();
      });
    }
  }

  void _saveSettings() async {
    int? count = int.tryParse(_tableCountCtrl.text);
    if (count != null && count > 0) {
      await _settingsService.updateSettings({'tableCount': count});
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Configuración guardada')));
    } else {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Número de mesas inválido'), backgroundColor: Colors.red));
    }
  }

  // === PRODUCT DIALOG ===
  void _showProductDialog({ProductModel? product}) {
    final isEdit = product != null;
    final nameCtrl = TextEditingController(text: product?.name ?? '');
    final priceCtrl = TextEditingController(text: product?.price.toString() ?? '');
    final imageCtrl = TextEditingController(text: product?.imageUrl ?? '');
    String selectedCategory = product?.category ?? 'fondos';
    bool isAvailable = product?.isAvailable ?? true; 
    List<String> selectedModifierGroupIds = List.from(product?.modifierGroupIds ?? []);
    final theme = Theme.of(context);

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(isEdit ? 'Editar Plato' : 'Nuevo Plato', style: TextStyle(color: theme.textTheme.titleLarge?.color)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(labelText: 'Nombre', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: priceCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Precio', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: selectedCategory,
                      decoration: const InputDecoration(labelText: 'Categoría', border: OutlineInputBorder()),
                      style: TextStyle(color: theme.textTheme.bodyLarge?.color),
                      dropdownColor: theme.cardColor,
                      items: ['fondos', 'entradas', 'bebidas', 'postres'].map((cat) {
                        return DropdownMenuItem(value: cat, child: Text(cat.toUpperCase()));
                      }).toList(),
                      onChanged: (val) => setDialogState(() => selectedCategory = val!),
                    ),
                    const SizedBox(height: 16),
                    
                    // Image Section
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: imageCtrl,
                            decoration: const InputDecoration(labelText: 'URL Imagen', border: OutlineInputBorder()),
                            onChanged: (_) => setDialogState(() {}), // Refresh preview
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Google Search Button
                        IconButton(
                          icon: const Icon(Icons.search),
                          tooltip: 'Buscar en Google',
                          onPressed: () async {
                            if (nameCtrl.text.isNotEmpty) {
                              final query = Uri.encodeComponent(nameCtrl.text);
                              final url = Uri.parse('https://www.google.com/search?tbm=isch&q=$query');
                              if (await canLaunchUrl(url)) {
                                await launchUrl(url, mode: LaunchMode.externalApplication);
                              }
                            } else {
                               ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Escribe un nombre primero')));
                            }
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // Image Preview
                    if (imageCtrl.text.isNotEmpty)
                      Container(
                        height: 150,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            imageCtrl.text,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => const Center(child: Icon(Icons.broken_image, size: 50, color: Colors.grey)),
                          ),
                        ),
                      ),
                    
                    const SizedBox(height: 16),
                    const Divider(),
                    
                    // Modifier Groups Section
                    Text('Grupos de Extras:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: theme.textTheme.bodyLarge?.color)),
                    const SizedBox(height: 8),
                    StreamBuilder<List<ModifierGroup>>(
                      stream: _modifierService.getGroups(),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) {
                          return const Padding(
                            padding: EdgeInsets.all(8.0),
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }
                        
                        final groups = snapshot.data!;
                        
                        if (groups.isEmpty) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8.0),
                            child: Text(
                              'No hay grupos de extras disponibles. Créalos en la pestaña "Extras".',
                              style: TextStyle(color: Colors.grey[600], fontSize: 12),
                            ),
                          );
                        }
                        
                        return Column(
                          children: groups.map((group) {
                            final isSelected = selectedModifierGroupIds.contains(group.id);
                            return CheckboxListTile(
                              dense: true,
                              title: Text(group.name, style: TextStyle(color: theme.textTheme.bodyMedium?.color)),
                              subtitle: Text(
                                '${group.options.length} opciones (Min: ${group.minSelection}, Max: ${group.maxSelection})',
                                style: TextStyle(fontSize: 11, color: theme.textTheme.bodySmall?.color),
                              ),
                              value: isSelected,
                              activeColor: theme.primaryColor,
                              onChanged: (bool? value) {
                                setDialogState(() {
                                  if (value == true) {
                                    selectedModifierGroupIds.add(group.id);
                                  } else {
                                    selectedModifierGroupIds.remove(group.id);
                                  }
                                });
                              },
                            );
                          }).toList(),
                        );
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCELAR')),
                ElevatedButton(
                  onPressed: () async {
                    final name = nameCtrl.text.trim();
                    final price = double.tryParse(priceCtrl.text);
                    
                    if (name.isEmpty || price == null || price <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Datos inválidos'), backgroundColor: Colors.red),
                      );
                      return;
                    }

                    final newProduct = ProductModel(
                      id: product?.id ?? '',
                      name: name,
                      price: price,
                      category: selectedCategory,
                      isAvailable: isAvailable,
                      modifierGroupIds: selectedModifierGroupIds,
                      imageUrl: imageCtrl.text.trim(),
                    );

                    await _menuService.saveProduct(newProduct);
                    if (mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(isEdit ? 'Plato actualizado' : 'Plato creado')),
                      );
                    }
                  },
                  child: Text(isEdit ? 'GUARDAR' : 'CREAR'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // === MODIFIER DIALOG ===
  void _showModifierDialog({ModifierGroup? group}) {
    final isEdit = group != null;
    final nameCtrl = TextEditingController(text: group?.name ?? '');
    final minCtrl = TextEditingController(text: group?.minSelection.toString() ?? '0');
    final maxCtrl = TextEditingController(text: group?.maxSelection.toString() ?? '1');
    List<ModifierOption> options = List.from(group?.options ?? []);
    final theme = Theme.of(context);

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(isEdit ? 'Editar Grupo de Extras' : 'Nuevo Grupo de Extras', style: TextStyle(color: theme.textTheme.titleLarge?.color)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(labelText: 'Nombre del Grupo', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: minCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Mínimo', border: OutlineInputBorder()),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: TextField(
                            controller: maxCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Máximo', border: OutlineInputBorder()),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Divider(),
                    const Text('Opciones:', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    
                    ...options.map((opt) {
                      return Card(
                        child: ListTile(
                          title: Text(opt.name),
                          subtitle: Text('+ S/ ${opt.price.toStringAsFixed(2)}'),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => setDialogState(() => options.remove(opt)),
                          ),
                        ),
                      );
                    }),
                    
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: () => _showAddOptionDialog(setDialogState, options),
                      icon: const Icon(Icons.add),
                      label: const Text('AGREGAR OPCIÓN'),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCELAR')),
                ElevatedButton(
                  onPressed: () async {
                    final name = nameCtrl.text.trim();
                    final min = int.tryParse(minCtrl.text);
                    final max = int.tryParse(maxCtrl.text);
                    
                    if (name.isEmpty || min == null || max == null || min < 0 || max < min) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Datos inválidos'), backgroundColor: Colors.red),
                      );
                      return;
                    }

                    final newGroup = ModifierGroup(
                      id: group?.id ?? '',
                      name: name,
                      minSelection: min,
                      maxSelection: max,
                      options: options,
                    );

                    await _modifierService.saveGroup(newGroup);
                    if (mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(isEdit ? 'Grupo actualizado' : 'Grupo creado')),
                      );
                    }
                  },
                  child: Text(isEdit ? 'GUARDAR' : 'CREAR'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showAddOptionDialog(StateSetter setDialogState, List<ModifierOption> options) {
    final optNameCtrl = TextEditingController();
    final optPriceCtrl = TextEditingController();
    final theme = Theme.of(context);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Nueva Opción', style: TextStyle(color: theme.textTheme.titleLarge?.color)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: optNameCtrl,
                decoration: const InputDecoration(labelText: 'Nombre', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: optPriceCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Precio Adicional', border: OutlineInputBorder()),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCELAR')),
            ElevatedButton(
              onPressed: () {
                final name = optNameCtrl.text.trim();
                final price = double.tryParse(optPriceCtrl.text);
                
                if (name.isNotEmpty && price != null && price >= 0) {
                  setDialogState(() {
                    options.add(ModifierOption(name: name, price: price));
                  });
                  Navigator.pop(context);
                }
              },
              child: const Text('AGREGAR'),
            ),
          ],
        );
      },
    );
  }

  // === COMBO DIALOG ===
  void _showComboDialog({ComboRule? rule}) {
    final isEdit = rule != null;
    String triggerCategory = rule?.triggerCategory ?? 'fondos';
    String targetCategory = rule?.targetCategory ?? 'entradas';
    final priceCtrl = TextEditingController(text: rule?.addOnPrice.toString() ?? '');
    final theme = Theme.of(context);

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(isEdit ? 'Editar Regla de Combo' : 'Nueva Regla de Combo', style: TextStyle(color: theme.textTheme.titleLarge?.color)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Si se selecciona un plato de:'),
                    DropdownButtonFormField<String>(
                      value: triggerCategory,
                      style: TextStyle(color: theme.textTheme.bodyLarge?.color),
                      dropdownColor: theme.cardColor,
                      items: ['fondos', 'entradas', 'bebidas', 'postres'].map((cat) {
                        return DropdownMenuItem(value: cat, child: Text(cat.toUpperCase()));
                      }).toList(),
                      onChanged: (val) => setDialogState(() => triggerCategory = val!),
                    ),
                    const SizedBox(height: 16),
                    const Text('Ofrecer agregar un plato de:'),
                    DropdownButtonFormField<String>(
                      value: targetCategory,
                      style: TextStyle(color: theme.textTheme.bodyLarge?.color),
                      dropdownColor: theme.cardColor,
                      items: ['fondos', 'entradas', 'bebidas', 'postres'].map((cat) {
                        return DropdownMenuItem(value: cat, child: Text(cat.toUpperCase()));
                      }).toList(),
                      onChanged: (val) => setDialogState(() => targetCategory = val!),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: priceCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Precio Fijo del Agregado',
                        helperText: 'El plato agregado cost será esto',
                        border: OutlineInputBorder()
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCELAR')),
                ElevatedButton(
                  onPressed: () async {
                    final price = double.tryParse(priceCtrl.text);
                    
                    if (price == null || price < 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Precio inválido'), backgroundColor: Colors.red),
                      );
                      return;
                    }

                    final newRule = ComboRule(
                      id: rule?.id ?? '',
                      triggerCategory: triggerCategory,
                      targetCategory: targetCategory,
                      addOnPrice: price,
                    );

                    await _comboService.saveRule(newRule);
                    if (mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(isEdit ? 'Regla actualizada' : 'Regla creada')),
                      );
                    }
                  },
                  child: Text(isEdit ? 'GUARDAR' : 'CREAR'),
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
      appBar: AppBar(
        title: const Text('Editar'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Platos', icon: Icon(Icons.restaurant)),
            Tab(text: 'Extras', icon: Icon(Icons.add_circle_outline)),
            Tab(text: 'Combos', icon: Icon(Icons.merge_type)),
            Tab(text: 'Config', icon: Icon(Icons.settings)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildProductsTab(),
          _buildModifiersTab(),
          _buildCombosTab(),
          _buildSettingsTab(),
        ],
      ),
      floatingActionButton: _tabController.index < 3
          ? FloatingActionButton(
              onPressed: () {
                if (_tabController.index == 0) {
                  _showProductDialog();
                } else if (_tabController.index == 1) {
                  _showModifierDialog();
                } else if (_tabController.index == 2) {
                  _showComboDialog();
                }
              },
              child: const Icon(Icons.add),
            )
          : null,
    );
  }

  Widget _buildSettingsTab() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Configuración General", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 20),
          TextField(
            controller: _tableCountCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Número Total de Mesas',
              helperText: 'Define cuántas mesas aparecerán en el selector',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _saveSettings,
            icon: const Icon(Icons.save),
            label: const Text('GUARDAR CONFIGURACIÓN'),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildProductsTab() {
    return StreamBuilder<List<ProductModel>>(
      stream: _menuService.getMenu(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final products = snapshot.data!;
        
        if (products.isEmpty) {
          return const Center(child: Text('No hay platos. Presiona + para agregar.'));
        }
        
        return ListView.builder(
          padding: const EdgeInsets.all(10),
          itemCount: products.length,
          itemBuilder: (context, index) {
            final prod = products[index];
            return Card(
              child: ListTile(
                leading: prod.imageUrl.isNotEmpty 
                  ? CircleAvatar(backgroundImage: NetworkImage(prod.imageUrl))
                  : CircleAvatar(child: Text(prod.name[0])),
                title: Text(prod.name),
                subtitle: Text('S/ ${prod.price} - ${prod.category}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Switch(
                      value: prod.isAvailable,
                      activeColor: Colors.green,
                      onChanged: (val) async {
                        final updatedProd = ProductModel(
                          id: prod.id,
                          name: prod.name,
                          price: prod.price,
                          category: prod.category,
                          isAvailable: val,
                          modifierGroupIds: prod.modifierGroupIds,
                          imageUrl: prod.imageUrl,
                        );
                        await _menuService.saveProduct(updatedProd);
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit, color: Colors.blue),
                      onPressed: () => _showProductDialog(product: prod),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => _menuService.deleteProduct(prod.id),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildModifiersTab() {
    return StreamBuilder<List<ModifierGroup>>(
      stream: _modifierService.getGroups(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final groups = snapshot.data!;

        if (groups.isEmpty) {
          return const Center(child: Text('No hay grupos de extras. Presiona + para agregar.'));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(10),
          itemCount: groups.length,
          itemBuilder: (context, index) {
            final group = groups[index];
            return Card(
              child: ExpansionTile(
                title: Text(group.name),
                subtitle: Text('Min: ${group.minSelection}, Max: ${group.maxSelection}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit, color: Colors.blue),
                      onPressed: () => _showModifierDialog(group: group),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => _modifierService.deleteGroup(group.id),
                    ),
                  ],
                ),
                children: group.options.map((opt) => ListTile(
                  title: Text(opt.name),
                  trailing: Text('+ S/ ${opt.price}'),
                )).toList(),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildCombosTab() {
    return StreamBuilder<List<ComboRule>>(
      stream: _comboService.getRules(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final rules = snapshot.data!;

        if (rules.isEmpty) {
          return const Center(child: Text('No hay reglas de combo. Presiona + para agregar.'));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(10),
          itemCount: rules.length,
          itemBuilder: (context, index) {
            final rule = rules[index];
            return Card(
              child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.merge_type)),
                title: Text('${rule.triggerCategory.toUpperCase()} + ${rule.targetCategory.toUpperCase()}'),
                subtitle: Text('Precio del agregado: S/ ${rule.addOnPrice.toStringAsFixed(2)}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit, color: Colors.blue),
                      onPressed: () => _showComboDialog(rule: rule),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => _comboService.deleteRule(rule.id),
                    ),
                  ],
                ),
                onTap: () => _showComboDialog(rule: rule),
              ),
            );
          },
        );
      },
    );
  }
}