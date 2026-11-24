import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/server_config_model.dart';
import '../providers/auth_provider.dart';
import '../providers/server_config_provider.dart';
import '../utils/agro_theme.dart';
import 'auth/pin_setup_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _hostController;
  late TextEditingController _portController;

  @override
  void initState() {
    super.initState();
    final cfg = context.read<ServerConfigProvider>().config;
    _hostController = TextEditingController(text: cfg.host);
    _portController = TextEditingController(text: cfg.port.toString());
  }

  @override
  void dispose() {
    _hostController.dispose();
    _portController.dispose();
    super.dispose();
  }

  Future<void> _handleSaveAndTest() async {
    if (!_formKey.currentState!.validate()) return;

    final host = _hostController.text.trim();
    final port = int.tryParse(_portController.text.trim()) ?? 8000;

    final provider = context.read<ServerConfigProvider>();
    final success = await provider.updateConfig(host, port);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Conexión exitosa con el servidor Ubuntu ($host:$port)'
              : 'No se pudo conectar al servidor. Verifique la IP y la red Wi-Fi.',
        ),
        backgroundColor: success ? AgroTheme.statusOnline : AgroTheme.statusOffline,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final serverProv = context.watch<ServerConfigProvider>();
    final authProv = context.watch<AuthProvider>();
    final cfg = serverProv.config;
    final currentUser = authProv.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Configuración y Cuenta'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Perfil de Usuario si está logueado
            if (currentUser != null) ...[
              Card(
                margin: EdgeInsets.zero,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 26,
                            backgroundColor: AgroTheme.primaryGreen.withOpacity(0.15),
                            child: const Icon(
                              Icons.person,
                              size: 32,
                              color: AgroTheme.primaryGreen,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  currentUser.nombreCompleto ?? currentUser.username,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Usuario: @${currentUser.username}',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const PinSetupScreen(),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.pin, size: 18),
                              label: const Text('Cambiar PIN'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () => authProv.logout(),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.red.shade600,
                                foregroundColor: Colors.white,
                              ),
                              icon: const Icon(Icons.logout, size: 18),
                              label: const Text('Cerrar Sesión'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],

            // Tarjeta de estado de conexión
            Card(
              margin: EdgeInsets.zero,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: (cfg.state == ConnectionStateEnum.connected
                                ? AgroTheme.statusOnline
                                : AgroTheme.statusOffline)
                            .withOpacity(0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        cfg.state == ConnectionStateEnum.connected
                            ? Icons.check_circle
                            : Icons.error_outline,
                        color: cfg.state == ConnectionStateEnum.connected
                            ? AgroTheme.statusOnline
                            : AgroTheme.statusOffline,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            cfg.state == ConnectionStateEnum.connected
                                ? 'Conectado a la Red Local'
                                : 'Sin Comunicación Local',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            cfg.state == ConnectionStateEnum.connected
                                ? 'Base de datos: ${cfg.databaseName ?? "campamento_agro_db"} (${cfg.latencyMs} ms)'
                                : (cfg.lastError ?? 'Servidor inaccesible en ${cfg.baseUrl}'),
                            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    )
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Formulario Parámetros de Red
            const Text(
              'Parámetros de Red LAN (Ubuntu Server)',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
            ),
            const SizedBox(height: 12),
            Form(
              key: _formKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: _hostController,
                    decoration: const InputDecoration(
                      labelText: 'Dirección IP del Servidor',
                      hintText: 'ej. 192.168.1.100',
                      prefixIcon: Icon(Icons.dns),
                    ),
                    keyboardType: TextInputType.text,
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) return 'Ingrese la IP local';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _portController,
                    decoration: const InputDecoration(
                      labelText: 'Puerto FastAPI',
                      hintText: '8000',
                      prefixIcon: Icon(Icons.numbers),
                    ),
                    keyboardType: TextInputType.number,
                    validator: (val) {
                      if (val == null || int.tryParse(val) == null) return 'Ingrese un puerto válido';
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: cfg.state == ConnectionStateEnum.testing ? null : _handleSaveAndTest,
                      icon: cfg.state == ConnectionStateEnum.testing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.network_check),
                      label: Text(
                        cfg.state == ConnectionStateEnum.testing
                            ? 'Probando Conexión...'
                            : 'Guardar y Probar Conexión',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AgroTheme.primaryGreen,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.blue.shade700, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Seguridad activa: PIN de 6 dígitos requerido al abrir la app y bloqueo automático tras 2 minutos de inactividad.',
                      style: TextStyle(fontSize: 12, color: Colors.blue.shade900),
                    ),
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
