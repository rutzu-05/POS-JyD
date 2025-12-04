import 'package:flutter/material.dart';
import 'package:restaurante/screens/home_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final AuthService _authService = AuthService();
  String? _lastUserId;

  @override
  void initState() {
    super.initState();
    _loadLastUser();
  }

  void _loadLastUser() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _lastUserId = prefs.getString('last_user_id');
    });
  }

  // Función para mostrar el diálogo del PIN
  void _showPinDialog(UserModel user) {
    final TextEditingController pinController = TextEditingController();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    bool isVerifying = false;

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            
            void attemptLogin() async {
              if (pinController.text.isEmpty) return;
              
              setStateDialog(() => isVerifying = true);
              
              // Verificar PIN
              bool isValid = await _authService.verifyPin(user.id, pinController.text.trim());
              
              if (!context.mounted) return;
              
              setStateDialog(() => isVerifying = false);

              if (isValid) {
                // Guardar usuario para la próxima
                final prefs = await SharedPreferences.getInstance();
                await prefs.setString('last_user_id', user.id);

                Navigator.pop(context); // Cierra el diálogo del PIN
                
                // ¡VÁMONOS AL HOME!
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => HomeScreen(currentUser: user)),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('PIN Incorrecto'), backgroundColor: Colors.red),
                );
                pinController.clear(); // Limpiar PIN si es incorrecto
              }
            }

            return AlertDialog(
              title: Text('Hola, ${user.name}', style: TextStyle(color: theme.textTheme.titleLarge?.color)),
              backgroundColor: theme.cardColor,
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Ingresa tu PIN de 4 dígitos:', style: TextStyle(color: theme.textTheme.bodyMedium?.color)),
                  const SizedBox(height: 10),
                  TextField(
                    controller: pinController,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    maxLength: 4,
                    textAlign: TextAlign.center,
                    onSubmitted: (_) => attemptLogin(),
                    style: TextStyle(
                      fontSize: 24, 
                      letterSpacing: 5, 
                      color: isDark ? Colors.white : Colors.black
                    ),
                    decoration: InputDecoration(
                      counterStyle: TextStyle(color: theme.textTheme.bodySmall?.color),
                      enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: theme.dividerColor)),
                      focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: theme.primaryColor)),
                    ),
                  ),
                ],
              ),
              actions: [
                if (isVerifying)
                  const Padding(
                    padding: EdgeInsets.all(8.0),
                    child: CircularProgressIndicator(),
                  )
                else
                  TextButton(
                    onPressed: attemptLogin,
                    child: const Text('ENTRAR', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  )
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      // Fondo con color del tema
      body: Container(
        color: theme.scaffoldBackgroundColor,
        child: Column(
          children: [
            const SizedBox(height: 60),
            Text(
              "JyD POS",
              style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, letterSpacing: 2, color: theme.primaryColor),
            ),
            const SizedBox(height: 10),
            Text("Selecciona tu usuario", style: TextStyle(fontSize: 16, color: theme.textTheme.bodyMedium?.color)),
            
            Expanded(
              child: StreamBuilder<List<UserModel>>(
                stream: _authService.getEmployees(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) return const Center(child: Text('Error al cargar'));
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  var users = snapshot.data ?? [];

                  // SI NO HAY USUARIOS, MOSTRAR BOTÓN DE INICIALIZAR
                  if (users.isEmpty) {
                    return Center(
                      child: ElevatedButton.icon(
                        onPressed: () async {
                           await _authService.createFirstAdmin();
                        },
                        icon: const Icon(Icons.add_moderator),
                        label: const Text('Crear Primer Admin (PIN: 1234)'),
                        style: ElevatedButton.styleFrom(padding: const EdgeInsets.all(20)),
                      ),
                    );
                  }

                  // ORDENAR: Último usuario primero
                  if (_lastUserId != null) {
                    users.sort((a, b) {
                      if (a.id == _lastUserId) return -1;
                      if (b.id == _lastUserId) return 1;
                      return 0;
                    });
                  }

                  // --- LÓGICA RESPONSIVA (CELULAR vs PC) ---
                  double screenWidth = MediaQuery.of(context).size.width;
                  int columns = screenWidth > 800 ? 4 : 2;
                  double aspectRatio = screenWidth > 800 ? 1.5 : 1.2;

                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1000),
                      child: GridView.builder(
                        padding: const EdgeInsets.all(20),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          childAspectRatio: aspectRatio,
                          crossAxisSpacing: 20,
                          mainAxisSpacing: 20,
                        ),
                        itemCount: users.length,
                        itemBuilder: (context, index) {
                          final user = users[index];
                          return Card(
                            elevation: 8,
                            shadowColor: Colors.black26,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                            color: theme.cardColor,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(20),
                              onTap: () => _showPinDialog(user),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  CircleAvatar(
                                    radius: 35,
                                    backgroundColor: _getRoleColor(user.role).withAlpha(51),
                                    child: Icon(Icons.person, size: 40, color: _getRoleColor(user.role)),
                                  ),
                                  const SizedBox(height: 15),
                                  Text(user.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                                  Text(user.role.toUpperCase(), style: TextStyle(color: theme.textTheme.bodySmall?.color, fontSize: 12)),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getRoleColor(String role) {
    switch (role) {
      case 'admin': return Colors.purple;
      case 'mozo': return Colors.blue;
      case 'cocina': return Colors.red;
      default: return Colors.grey;
    }
  }
}