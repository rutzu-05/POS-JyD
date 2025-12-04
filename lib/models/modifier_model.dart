class ModifierOption {
  final String name;
  final double price; // Precio extra (ej: Huevo +3.00)

  ModifierOption({required this.name, required this.price});

  Map<String, dynamic> toMap() => {'name': name, 'price': price};
  
  factory ModifierOption.fromMap(Map<String, dynamic> map) {
    return ModifierOption(
      name: map['name'] ?? '',
      price: (map['price'] ?? 0).toDouble(),
    );
  }
}

class ModifierGroup {
  final String id;
  final String name; // Ej: "Término de Carne", "Adicionales"
  final int minSelection; // 1 = Obligatorio
  final int maxSelection; // 1 = RadioButton, >1 = Checkbox
  final List<ModifierOption> options;

  ModifierGroup({
    required this.id,
    required this.name,
    required this.minSelection,
    required this.maxSelection,
    required this.options,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'minSelection': minSelection,
      'maxSelection': maxSelection,
      'options': options.map((x) => x.toMap()).toList(),
    };
  }

  factory ModifierGroup.fromMap(Map<String, dynamic> map, String id) {
    return ModifierGroup(
      id: id,
      name: map['name'] ?? '',
      minSelection: map['minSelection'] ?? 0,
      maxSelection: map['maxSelection'] ?? 1,
      options: List<ModifierOption>.from(
        (map['options'] ?? []).map((x) => ModifierOption.fromMap(x)),
      ),
    );
  }
}