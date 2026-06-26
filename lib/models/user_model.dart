class UserModel {
  final String id;
  final String name;
  final String email; // Opcional para mozos, útil para admin
  final String role; // 'admin', 'mozo', 'cocina'
  final String? pin; // Opcional, se almacenará en una subcolección privada
  final bool isActive;
  final List<String> permissions; // Lista de pantallas permitidas

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.pin,
    required this.isActive,
    this.permissions = const [],
  });

  // Convertir de Firestore (JSON) a nuestro Objeto Usuario
  factory UserModel.fromMap(Map<String, dynamic> map, String documentId) {
    return UserModel(
      id: documentId,
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      role: map['role'] ?? 'mozo',
      pin: map['pin']?.toString(), // Puede ser null si viene de la colección pública
      isActive: map['isActive'] ?? true,
      permissions: List<String>.from(map['permissions'] ?? []),
    );
  }

  // Convertir de nuestro Objeto a Firestore (para guardar la info pública)
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'role': role,
      'isActive': isActive,
      'permissions': permissions,
    };
  }
}