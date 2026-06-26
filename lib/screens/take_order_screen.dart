import 'package:flutter/material.dart';
import '../models/product_model.dart';
import '../models/order_model.dart';
import '../models/user_model.dart';
import '../models/modifier_model.dart';
import '../services/menu_service.dart';
import '../services/order_service.dart';
import '../services/modifier_service.dart';
import '../services/settings_service.dart';
import '../services/combo_service.dart';
import 'home_screen.dart';

class TakeOrderScreen extends StatefulWidget {
  final UserModel currentUser;

  const TakeOrderScreen({super.key, required this.currentUser});

  @override
  State<TakeOrderScreen> createState() => _TakeOrderScreenState();
}

class _TakeOrderScreenState extends State<TakeOrderScreen> {
  final MenuService _menuService = MenuService();
  final OrderService _orderService = OrderService();
  final ModifierService _modifierService = ModifierService();
  final SettingsService _settingsService = SettingsService();
  final ComboService _comboService = ComboService();

  List<OrderItem> cart = [];
  int tableNumber = 0;
  String selectedCategory = 'fondos';
  int totalTables = 15;
  List<ComboRule> comboRules = [];
  String searchQuery = ''; // Search query state

  @override
  void initState() {
    super.initState();
    _loadSettingsAndRules();
  }

  void _loadSettingsAndRules() async {
    final settings = await _settingsService.getSettings();
    _comboService.getRules().listen((rules) {
      if (mounted) setState(() => comboRules = rules);
    });
    
    if (mounted) {
      setState(() {
        totalTables = settings['tableCount'] ?? 15;
      });
      Future.delayed(Duration.zero, () => _showTableSelector());
    }
  }

  void _showTableSelector() {
    double screenWidth = MediaQuery.of(context).size.width;
    bool isPC = screenWidth > 800;
    
    Widget content(ScrollController? scrollController) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Selecciona la Mesa', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                if (isPC) IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
              ],
            ),
            const Divider(),
            Expanded(
              child: GridView.builder(
                controller: scrollController,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 5, crossAxisSpacing: 15, mainAxisSpacing: 15),
                itemCount: totalTables,
                itemBuilder: (context, index) => _buildTableButton(index + 1),
              ),
            ),
          ],
        ),
      );
    }

    if (isPC) {
      showDialog(
        context: context,
        barrierDismissible: true,
        builder: (context) => Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: SizedBox(width: 600, height: 500, child: content(null)),
        ),
      ).then((_) {
        if (tableNumber == 0 && mounted) Navigator.pop(context);
      });
    } else {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) => DraggableScrollableSheet(
          initialChildSize: 0.7,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          builder: (context, scrollController) => content(scrollController),
        ),
      ).then((_) {
        if (tableNumber == 0 && mounted) Navigator.pop(context);
      });
    }
  }

  Widget _buildTableButton(int mesa) {
    bool isSelected = tableNumber == mesa;
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        padding: EdgeInsets.zero,
        backgroundColor: isSelected ? Theme.of(context).primaryColor : Theme.of(context).cardColor,
        foregroundColor: isSelected ? Colors.white : Theme.of(context).textTheme.bodyLarge?.color,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      ),
      onPressed: () {
        setState(() => tableNumber = mesa);
        Navigator.pop(context);
      },
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text('$mesa', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
      ),
    );
  }

  double get totalCartPrice => cart.fold(0, (sum, item) => sum + (item.priceAtMoment * item.quantity));

  void _checkAndOfferCombo(ProductModel product) async {
    final rule = comboRules.firstWhere(
      (r) => r.triggerCategory == product.category,
      orElse: () => ComboRule(id: '', triggerCategory: '', targetCategory: '', addOnPrice: 0),
    );

    if (rule.id.isNotEmpty) {
      bool? accepted = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('¡Oferta Especial!'),
          content: Text('¿Deseas agregar un ${rule.targetCategory.toUpperCase()} por solo S/ ${rule.addOnPrice.toStringAsFixed(2)}?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('NO, GRACIAS'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('SÍ, AGREGAR'),
            ),
          ],
        ),
      );

      if (accepted == true) {
        _showComboTargetSelector(rule, product);
        return; 
      }
    }

    _addToCartWithModifiers(product);
  }

  void _showComboTargetSelector(ComboRule rule, ProductModel triggerProduct) {
    ProductModel? selectedTarget;
    
    showDialog(
      context: context,
      barrierDismissible: false, // Prevent dismissing by tapping outside
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              child: Container(
                padding: const EdgeInsets.all(20),
                width: 600,
                height: 600,
                child: Column(
                  children: [
                    Text('Selecciona tu ${rule.targetCategory.toUpperCase()}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    Expanded(
                      child: FutureBuilder<List<ProductModel>>(
                        future: _menuService.getMenuOnce(),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                          if (snapshot.hasError || !snapshot.hasData) return const Center(child: Text('Error al cargar opciones'));
                          final targets = snapshot.data!.where((p) => p.category == rule.targetCategory && p.isAvailable).toList();
                          
                          return GridView.builder(
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2, childAspectRatio: 1.2, crossAxisSpacing: 10, mainAxisSpacing: 10),
                            itemCount: targets.length,
                            itemBuilder: (context, index) {
                              final target = targets[index];
                              final isSelected = selectedTarget?.id == target.id;
                              
                              return GestureDetector(
                                onTap: () {
                                  setDialogState(() {
                                    selectedTarget = target;
                                  });
                                },
                                child: Card(
                                  color: isSelected ? Colors.orange[100] : null,
                                  shape: isSelected ? RoundedRectangleBorder(side: const BorderSide(color: Colors.orange, width: 3), borderRadius: BorderRadius.circular(10)) : null,
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      if (target.imageUrl.isNotEmpty) 
                                        Expanded(child: Image.network(target.imageUrl, fit: BoxFit.cover))
                                      else
                                        const Icon(Icons.fastfood, size: 40, color: Colors.orange),
                                      Text(target.name, textAlign: TextAlign.center),
                                      Text('S/ ${rule.addOnPrice.toStringAsFixed(2)}', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton(
                          onPressed: () {
                            // Show confirmation dialog before cancelling
                            showDialog(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text('Cancelar Orden'),
                                content: const Text('Esta orden se cancelará. ¿Estás seguro?'),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context), // Deny: Stay in selection
                                    child: const Text('DENEGAR'),
                                  ),
                                  ElevatedButton(
                                    onPressed: () {
                                      Navigator.pop(context); // Close confirm dialog
                                      Navigator.pop(context); // Close selection dialog
                                    },
                                    style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                                    child: const Text('ACEPTAR'),
                                  ),
                                ],
                              ),
                            );
                          },
                          child: const Text('CANCELAR', style: TextStyle(color: Colors.red)),
                        ),
                        ElevatedButton(
                          onPressed: selectedTarget != null ? () {
                            _addToCartWithModifiers(triggerProduct);
                            // Naming format: Combo: Main + Entry
                            String comboName = "Combo: ${triggerProduct.name} + ${selectedTarget!.name}";
                            _addOrUpdateCartItem(selectedTarget!, 1, rule.addOnPrice, comboName, isComboPart: true);
                            Navigator.pop(context);
                          } : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green, 
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15)
                          ),
                          child: const Text('CONFIRMAR'),
                        ),
                      ],
                    )
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _addToCartWithModifiers(ProductModel product) async {
    if (product.modifierGroupIds.isEmpty) {
      _showSimpleAddDialog(product);
      return;
    }

    showDialog(context: context, barrierDismissible: false, builder: (_) => const Center(child: CircularProgressIndicator()));
    final groups = await _modifierService.getGroupsByIds(product.modifierGroupIds);
    if (!mounted) return;
    Navigator.pop(context);

    int quantity = 1;
    String manualNotes = '';
    Map<String, List<ModifierOption>> selectedOptions = {};
    for (var g in groups) { selectedOptions[g.id] = []; }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            double extrasPrice = 0;
            selectedOptions.forEach((key, options) {
              for (var opt in options) { extrasPrice += opt.price; }
            });
            double unitPriceTotal = product.price + extrasPrice;
            double finalPrice = unitPriceTotal * quantity;

            bool isValid = true;
            for (var g in groups) {
              if (selectedOptions[g.id]!.length < g.minSelection) isValid = false;
            }

            return Container(
              padding: const EdgeInsets.all(20),
              height: MediaQuery.of(context).size.height * 0.85,
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  Text('Precio Base: S/ ${product.price.toStringAsFixed(2)}', style: const TextStyle(color: Colors.grey)),
                  const Divider(),
                  Expanded(
                    child: ListView.builder(
                      itemCount: groups.length,
                      itemBuilder: (context, index) {
                        final group = groups[index];
                        final currentSelections = selectedOptions[group.id]!;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8.0),
                              child: Row(
                                children: [
                                  Text(group.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                                  const SizedBox(width: 10),
                                  if (group.minSelection > 0)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(color: Colors.red[100], borderRadius: BorderRadius.circular(4)),
                                      child: const Text('Obligatorio', style: TextStyle(color: Colors.red, fontSize: 10)),
                                    ),
                                ],
                              ),
                            ),
                            ...group.options.map((option) {
                              final isSelected = currentSelections.any((sel) => sel.name == option.name);
                              return CheckboxListTile(
                                title: Text(option.name),
                                subtitle: option.price > 0 ? Text('+ S/ ${option.price.toStringAsFixed(2)}') : null,
                                value: isSelected,
                                activeColor: Colors.orange,
                                dense: true,
                                controlAffinity: ListTileControlAffinity.leading,
                                onChanged: (val) {
                                  setModalState(() {
                                    if (group.maxSelection == 1) {
                                      selectedOptions[group.id] = [option];
                                    } else {
                                      if (val == true) {
                                        if (currentSelections.length < group.maxSelection) currentSelections.add(option);
                                      } else {
                                        currentSelections.removeWhere((element) => element.name == option.name);
                                      }
                                    }
                                  });
                                },
                              );
                            }),
                            const Divider(),
                          ],
                        );
                      },
                    ),
                  ),
                  TextField(
                    decoration: const InputDecoration(labelText: 'Notas adicionales (Opcional)', border: OutlineInputBorder()),
                    onChanged: (val) => manualNotes = val,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          IconButton(icon: const Icon(Icons.remove), onPressed: () { if(quantity>1) setModalState(()=>quantity--); }),
                          Text('$quantity', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                          IconButton(icon: const Icon(Icons.add), onPressed: () { setModalState(()=>quantity++); }),
                        ],
                      ),
                      ElevatedButton(
                        onPressed: isValid ? () {
                          String finalNotes = "";
                          selectedOptions.forEach((groupId, opts) {
                             if(opts.isNotEmpty) {
                               final groupName = groups.firstWhere((g) => g.id == groupId).name;
                               final optNames = opts.map((o) => o.name).join(", ");
                               finalNotes += "[$groupName: $optNames] ";
                             }
                          });
                          if (manualNotes.isNotEmpty) finalNotes += "| Nota: $manualNotes";
                          _addOrUpdateCartItem(product, quantity, unitPriceTotal, finalNotes);
                          Navigator.pop(context);
                        } : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isValid ? Colors.green : Colors.grey,
                          padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                        ),
                        child: Text('AGREGAR S/ ${finalPrice.toStringAsFixed(2)}'),
                      )
                    ],
                  )
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showSimpleAddDialog(ProductModel product) {
    int quantity = 1;
    String notes = '';
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: Text(product.name),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Precio: S/ ${product.price.toStringAsFixed(2)}'),
                  const SizedBox(height: 15),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(icon: const Icon(Icons.remove_circle, color: Colors.red), onPressed: () { if (quantity > 1) setStateDialog(() => quantity--); }),
                      Text('$quantity', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                      IconButton(icon: const Icon(Icons.add_circle, color: Colors.green), onPressed: () => setStateDialog(() => quantity++)),
                    ],
                  ),
                  TextField(decoration: const InputDecoration(labelText: 'Notas'), onChanged: (val) => notes = val),
                ],
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCELAR')),
                ElevatedButton(
                  onPressed: () {
                    _addOrUpdateCartItem(product, quantity, product.price, notes);
                    Navigator.pop(context);
                  },
                  child: const Text('AGREGAR'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _addOrUpdateCartItem(ProductModel product, int quantity, double unitPrice, String notes, {bool isComboPart = false}) {
    setState(() {
      // If it's a combo part, we might want to treat it differently or merge it.
      // For now, we treat it as a separate line item but with a special name if passed.
      // If 'isComboPart' is true, 'notes' actually contains the combo name override "Combo: Main + Entry".
      // Wait, if I change the name in the cart item, it will show up correctly.
      
      String itemName = isComboPart ? notes : product.name; // Use notes as name if combo part (hacky but works for now based on my logic above)
      String itemNotes = isComboPart ? "" : notes; // Clear notes if used for name

      final existingIndex = cart.indexWhere((item) => 
        item.productId.trim() == product.id.trim() && item.notes.trim() == itemNotes.trim() && item.name == itemName
      );

      if (existingIndex != -1) {
        final existingItem = cart[existingIndex];
        cart[existingIndex] = OrderItem(
          productId: existingItem.productId,
          name: existingItem.name,
          priceAtMoment: existingItem.priceAtMoment, 
          quantity: existingItem.quantity + quantity,
          notes: existingItem.notes,
        );
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Se actualizó: $itemName (+ $quantity)')));
      } else {
        cart.add(OrderItem(
          productId: product.id,
          name: itemName,
          priceAtMoment: unitPrice,
          quantity: quantity,
          notes: itemNotes.trim(),
        ));
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Agregado: $itemName')));
      }
    });
  }

  void _sendOrderToKitchen() async {
    if (cart.isEmpty) return;
    
    // Validación de mesa
    if (tableNumber <= 0) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Por favor, selecciona una mesa válida antes de enviar el pedido.'),
            backgroundColor: Colors.red,
          ),
        );
      }
      _showTableSelector();
      return;
    }

    // Mostrar indicador de carga
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final newOrder = OrderModel(
        id: '', tableNumber: tableNumber, waiterName: widget.currentUser.name,
        status: 'pending', totalPrice: totalCartPrice, timestamp: DateTime.now(), items: cart,
      );
      await _orderService.sendOrder(newOrder);
      
      if (mounted) {
        Navigator.pop(context); // Cerrar indicador de carga
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('¡Orden enviada! 👨‍🍳'), backgroundColor: Colors.green)
        );
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => HomeScreen(currentUser: widget.currentUser)),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // Cerrar indicador de carga
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al enviar la orden: $e. Verifica tu conexión.'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  void _showCartSummary() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        height: 400,
        child: Column(
          children: [
            const Text('Resumen del Pedido', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const Divider(),
            Expanded(
              child: ListView.builder(
                itemCount: cart.length,
                itemBuilder: (context, index) {
                  final item = cart[index];
                  return ListTile(
                    title: Text('${item.quantity}x ${item.name}'),
                    subtitle: item.notes.isNotEmpty ? Text(item.notes, style: const TextStyle(color: Colors.grey, fontSize: 12)) : null,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('S/ ${(item.priceAtMoment * item.quantity).toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                        IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () {
                          setState(() => cart.removeAt(index));
                          Navigator.pop(context); _showCartSummary();
                        }),
                      ],
                    ),
                  );
                },
              ),
            ),
            ElevatedButton.icon(
              onPressed: _sendOrderToKitchen,
              icon: const Icon(Icons.send),
              label: Text('ENVIAR S/ ${totalCartPrice.toStringAsFixed(2)}'),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15)),
            )
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    double childAspectRatio = screenWidth > 800 ? 1.2 : 0.8;

    return Scaffold(
      appBar: AppBar(
        title: Text(tableNumber == 0 ? 'Seleccionando Mesa...' : 'Mesa $tableNumber'),
        actions: [
          IconButton(icon: const Icon(Icons.table_restaurant), onPressed: _showTableSelector)
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(50),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Buscar plato...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Theme.of(context).cardColor,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
              ),
              onChanged: (val) {
                setState(() {
                  searchQuery = val.toLowerCase();
                });
              },
            ),
          ),
        ),
      ),
      floatingActionButton: cart.isNotEmpty
          ? FloatingActionButton.extended(
              onPressed: _showCartSummary,
              backgroundColor: Theme.of(context).primaryColor,
              icon: const Icon(Icons.shopping_cart_checkout),
              label: Text('S/ ${totalCartPrice.toStringAsFixed(2)}'),
            )
          : null,
      body: Column(
        children: [
          // CATEGORY TABS
          Container(
            height: 60,
            margin: const EdgeInsets.symmetric(vertical: 10),
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              children: ['fondos', 'entradas', 'bebidas', 'postres'].map((cat) {
                final isSelected = selectedCategory == cat;
                return Padding(
                  padding: const EdgeInsets.only(right: 15),
                  child: GestureDetector(
                    onTap: () => setState(() => selectedCategory = cat),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      decoration: BoxDecoration(
                        color: isSelected ? Theme.of(context).primaryColor : Theme.of(context).cardColor,
                        borderRadius: BorderRadius.circular(12),
                        border: isSelected ? null : Border.all(color: Colors.white10),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        cat.toUpperCase(),
                        style: TextStyle(
                          color: isSelected ? Colors.white : Theme.of(context).textTheme.bodyMedium?.color,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          
          // PRODUCT GRID
          Expanded(
            child: FutureBuilder<List<ProductModel>>(
              future: _menuService.getMenuOnce(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                if (snapshot.hasError) return const Center(child: Text('Error al cargar la carta'));
                if (!snapshot.hasData) return const Center(child: Text('No hay platos aquí'));
                
                // Filter by category AND search query
                // Note: We now include unavailable products but display them differently
                final products = snapshot.data!.where((p) {
                  final matchesCategory = p.category == selectedCategory;
                  final matchesSearch = p.name.toLowerCase().contains(searchQuery);
                  return matchesCategory && matchesSearch;
                }).toList();

                if (products.isEmpty) return const Center(child: Text('No hay platos aquí'));

                return GridView.builder(
                  padding: const EdgeInsets.all(15),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: screenWidth > 600 ? 4 : 2, 
                    childAspectRatio: childAspectRatio,
                    crossAxisSpacing: 15, 
                    mainAxisSpacing: 15
                  ),
                  itemCount: products.length,
                  itemBuilder: (context, index) {
                    final prod = products[index];
                    final isAvailable = prod.isAvailable;

                    return GestureDetector(
                      onTap: isAvailable ? () => _checkAndOfferCombo(prod) : null,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardColor,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 5, offset: const Offset(0, 3))],
                        ),
                        foregroundDecoration: isAvailable ? null : const BoxDecoration(
                          color: Colors.grey,
                          backgroundBlendMode: BlendMode.saturation,
                        ),
                        child: Opacity(
                          opacity: isAvailable ? 1.0 : 0.5,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // IMAGE
                              Expanded(
                                flex: 3,
                                child: ClipRRect(
                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                                  child: prod.imageUrl.isNotEmpty
                                    ? Image.network(prod.imageUrl, fit: BoxFit.cover, errorBuilder: (context, error, stackTrace) => const Icon(Icons.fastfood, size: 50, color: Colors.white24))
                                    : Center(child: Icon(Icons.fastfood, size: 50, color: Theme.of(context).primaryColor)),
                                ),
                              ),
                              // INFO
                              Expanded(
                                flex: 2,
                                child: Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        prod.name, 
                                        textAlign: TextAlign.center, 
                                        maxLines: 2, 
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        isAvailable ? 'S/ ${prod.price.toStringAsFixed(2)}' : 'AGOTADO', 
                                        style: TextStyle(
                                          color: isAvailable ? Theme.of(context).primaryColor : Colors.red, 
                                          fontWeight: FontWeight.bold
                                        )
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}