import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import '../services/settings_service.dart';
import '../models/user_model.dart';

class SettingsScreen extends StatefulWidget {
  final UserModel currentUser;
  
  const SettingsScreen({super.key, required this.currentUser});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final SettingsService _settingsService = SettingsService();
  final TextEditingController _tableCountCtrl = TextEditingController();
  final TextEditingController _rucCtrl = TextEditingController(); // Controller for RUC
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  void _loadSettings() async {
    final settings = await _settingsService.getSettings();
    setState(() {
      _tableCountCtrl.text = (settings['tableCount'] ?? 15).toString();
      _rucCtrl.text = (settings['ruc'] ?? '20123456789').toString(); // Load RUC
      _isLoading = false;
    });
  }

  void _saveSettings() async {
    // Verificar si el usuario es admin
    bool isAdmin = widget.currentUser.role == 'admin';
    if (!isAdmin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Solo administradores pueden modificar estas configuraciones')),
      );
      return;
    }
    
    int? tables = int.tryParse(_tableCountCtrl.text);
    String ruc = _rucCtrl.text.trim();

    if (tables != null && tables > 0 && ruc.isNotEmpty) {
      await _settingsService.updateSettings({
        'tableCount': tables,
        'ruc': ruc,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Configuración guardada')));
        Navigator.pop(context);
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Datos inválidos')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Configuración'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'Apariencia',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                Card(
                  child: Column(
                    children: [
                      RadioListTile<ThemeMode>(
                        title: const Text('Tema del Dispositivo (Por defecto)'),
                        value: ThemeMode.system,
                        groupValue: themeProvider.themeMode,
                        onChanged: (value) => themeProvider.setTheme(value!),
                      ),
                      RadioListTile<ThemeMode>(
                        title: const Text('Modo Claro'),
                        value: ThemeMode.light,
                        groupValue: themeProvider.themeMode,
                        onChanged: (value) => themeProvider.setTheme(value!),
                      ),
                      RadioListTile<ThemeMode>(
                        title: const Text('Modo Oscuro'),
                        value: ThemeMode.dark,
                        groupValue: themeProvider.themeMode,
                        onChanged: (value) => themeProvider.setTheme(value!),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'General',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        TextField(
                          controller: _tableCountCtrl,
                          keyboardType: TextInputType.number,
                          enabled: widget.currentUser.role == 'admin',
                          decoration: InputDecoration(
                            labelText: 'Cantidad de Mesas',
                            helperText: widget.currentUser.role == 'admin' 
                              ? 'Número total de mesas en el restaurante'
                              : 'Solo administradores pueden modificar este valor',
                            icon: Icon(Icons.table_restaurant),
                          ),
                        ),
                        const SizedBox(height: 20),
                        TextField(
                          controller: _rucCtrl,
                          keyboardType: TextInputType.number,
                          enabled: widget.currentUser.role == 'admin',
                          decoration: InputDecoration(
                            labelText: 'RUC del Negocio',
                            helperText: widget.currentUser.role == 'admin'
                              ? 'Se mostrará en los tickets'
                              : 'Solo administradores pueden modificar este valor',
                            icon: Icon(Icons.badge),
                          ),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _saveSettings,
                            child: const Text('GUARDAR CAMBIOS'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
