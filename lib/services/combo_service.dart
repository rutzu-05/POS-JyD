import 'package:cloud_firestore/cloud_firestore.dart';

class ComboRule {
  final String id;
  final String triggerCategory; // e.g., 'fondos'
  final String targetCategory;  // e.g., 'entradas'
  final double addOnPrice; // Price of the target item when part of this combo

  ComboRule({
    required this.id,
    required this.triggerCategory,
    required this.targetCategory,
    required this.addOnPrice,
  });

  Map<String, dynamic> toMap() {
    return {
      'triggerCategory': triggerCategory,
      'targetCategory': targetCategory,
      'addOnPrice': addOnPrice,
    };
  }

  factory ComboRule.fromMap(Map<String, dynamic> map, String id) {
    return ComboRule(
      id: id,
      triggerCategory: map['triggerCategory'] ?? '',
      targetCategory: map['targetCategory'] ?? '',
      addOnPrice: (map['addOnPrice'] ?? 0).toDouble(),
    );
  }
}

class ComboService {
  final CollectionReference _combosRef = FirebaseFirestore.instance.collection('combo_rules');

  Stream<List<ComboRule>> getRules() {
    return _combosRef.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return ComboRule.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }).toList();
    });
  }

  Future<void> saveRule(ComboRule rule) async {
    if (rule.id.isEmpty) {
      await _combosRef.add(rule.toMap());
    } else {
      await _combosRef.doc(rule.id).update(rule.toMap());
    }
  }

  Future<void> deleteRule(String id) async {
    await _combosRef.doc(id).delete();
  }
}
