import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/server_config_provider.dart';
import '../utils/agro_theme.dart';
import '../utils/formatters.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({Key? key}) : super(key: key);

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;
  String? _errorMessage;

  Map<String, dynamic>? _stats;
  List<dynamic> _users = [];

  // Estado para la pestaña de datos por usuario
  int _selectedUserId = 0; // 0 = Todos
  Map<String, dynamic>? _selectedUserData;
  bool _isLoadingUserData = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadAdminData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAdminData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final api = context.read<ServerConfigProvider>().apiService;
      final statsFuture = api.getAdminStats();
      final usersFuture = api.getAdminUsers();

      final results = await Future.wait([statsFuture, usersFuture]);
      if (mounted) {
        setState(() {
          _stats = results[0] as Map<String, dynamic>;
          _users = results[1] as List<dynamic>;
          _isLoading = false;
        });
        _loadUserReadings(_selectedUserId);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Error al cargar datos administrativos: $e';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadUserReadings(int idUsuario) async {
    setState(() {
      _isLoadingUserData = true;
      _selectedUserId = idUsuario;
    });

    try {
      final api = context.read<ServerConfigProvider>().apiService;
      final data = await api.getAdminUserReadings(idUsuario, limit: 100);
      if (mounted) {
        setState(() {
          _selectedUserData = data;
          _isLoadingUserData = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingUserData = false;
        });
      }
    }
  }

  Future<void> _toggleUserStatus(int idUsuario, bool currentStatus) async {
    try {
      final api = context.read<ServerConfigProvider>().apiService;
      await api.toggleUserStatus(idUsuario, !currentStatus);
      _loadAdminData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(!currentStatus ? 'Usuario activado' : 'Usuario desactivado'),
            backgroundColor: !currentStatus ? AgroTheme.statusOnline : AgroTheme.statusOffline,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AgroTheme.statusOffline),
        );
      }
    }
  }

  Future<void> _revokeSession(int idUsuario, String username) async {
    try {
      final api = context.read<ServerConfigProvider>().apiService;
      await api.revokeUserSession(idUsuario);
      _loadAdminData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Sesión de @$username cerrada exitosamente.'),
            backgroundColor: AgroTheme.statusOnline,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al cerrar sesión: $e'), backgroundColor: AgroTheme.statusOffline),
        );
      }
    }
  }

  void _showCreateUserDialog() {
    final userCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.person_add, color: AgroTheme.primaryGreen),
            SizedBox(width: 8),
            Text('Nuevo Usuario / Operador', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: userCtrl,
                  decoration: const InputDecoration(labelText: 'Nombre de usuario *', prefixIcon: Icon(Icons.account_circle)),
                  validator: (v) => (v == null || v.trim().length < 3) ? 'Mínimo 3 caracteres' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Nombre completo (opcional)', prefixIcon: Icon(Icons.badge)),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: passCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Contraseña *', prefixIcon: Icon(Icons.lock)),
                  validator: (v) => (v == null || v.length < 6) ? 'Mínimo 6 caracteres' : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(ctx);
              try {
                final api = context.read<ServerConfigProvider>().apiService;
                await api.createAdminUser(
                  username: userCtrl.text.trim(),
                  password: passCtrl.text,
                  nombreCompleto: nameCtrl.text.trim(),
                );
                _loadAdminData();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Usuario @${userCtrl.text.trim()} creado exitosamente.'), backgroundColor: AgroTheme.statusOnline),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error al crear: $e'), backgroundColor: AgroTheme.statusOffline),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AgroTheme.primaryGreen, foregroundColor: Colors.white),
            child: const Text('Crear'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.admin_panel_settings, color: Colors.amberAccent),
            SizedBox(width: 8),
            Text('Panel Administrativo'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualizar',
            onPressed: _loadAdminData,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.amberAccent,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(icon: Icon(Icons.people), text: 'Usuarios'),
            Tab(icon: Icon(Icons.analytics), text: 'Muestras de Campo'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline, size: 48, color: AgroTheme.statusOffline),
                        const SizedBox(height: 12),
                        Text(_errorMessage!, textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _loadAdminData,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Reintentar'),
                        ),
                      ],
                    ),
                  ),
                )
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildUsersTab(),
                    _buildReadingsTab(),
                  ],
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showCreateUserDialog,
        backgroundColor: AgroTheme.primaryGreen,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add),
        label: const Text('Nuevo Usuario'),
      ),
    );
  }

  Widget _buildUsersTab() {
    return RefreshIndicator(
      onRefresh: _loadAdminData,
      child: ListView(
        padding: const EdgeInsets.all(14.0),
        children: [
          _buildKpiGrid(),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Usuarios Registrados (${_users.length})',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
              ),
              OutlinedButton.icon(
                onPressed: _showCreateUserDialog,
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Crear'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AgroTheme.primaryGreen,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_users.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(24.0),
                child: Center(child: Text('No hay usuarios registrados aún.')),
              ),
            )
          else
            ..._users.map((u) {
              final idUsuario = u['id_usuario'] as int;
              final username = u['username'] as String;
              final nombreCompleto = u['nombre_completo'] as String?;
              final activo = u['activo'] as bool? ?? true;
              final online = u['tiene_sesion_activa'] as bool? ?? false;
              final totalLecturas = u['total_lecturas'] as int? ?? 0;
              final ultimaLecturaStr = u['ultima_lectura'] as String?;

              return Card(
                elevation: 1,
                margin: const EdgeInsets.only(bottom: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                child: Padding(
                  padding: const EdgeInsets.all(14.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 20,
                            backgroundColor: username == 'admin' ? Colors.amber.shade100 : AgroTheme.primaryGreen.withOpacity(0.12),
                            child: Icon(
                              username == 'admin' ? Icons.admin_panel_settings : Icons.person,
                              color: username == 'admin' ? Colors.amber.shade900 : AgroTheme.primaryGreen,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      '@$username',
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                    ),
                                    const SizedBox(width: 6),
                                    if (username == 'admin')
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: Colors.amber.shade100,
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(color: Colors.amber.shade400),
                                        ),
                                        child: Text(
                                          'ADMIN',
                                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.amber.shade900),
                                        ),
                                      ),
                                  ],
                                ),
                                if (nombreCompleto != null && nombreCompleto.isNotEmpty)
                                  Text(nombreCompleto, style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
                              ],
                            ),
                          ),
                          // Badges Online / Offline
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: online ? Colors.green.shade50 : Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: online ? Colors.green.shade300 : Colors.grey.shade300),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: online ? AgroTheme.statusOnline : Colors.grey,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  online ? 'En línea' : 'Desconectado',
                                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: online ? Colors.green.shade900 : Colors.grey.shade700),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                const Icon(Icons.science, size: 15, color: AgroTheme.waterBlue),
                                const SizedBox(width: 4),
                                Text('$totalLecturas lecturas', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Text(
                              ultimaLecturaStr != null
                                  ? 'Últ: ${Formatters.timeAgo(DateTime.parse(ultimaLecturaStr))}'
                                  : 'Sin mediciones',
                              textAlign: TextAlign.end,
                              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      // Acciones
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton.icon(
                            onPressed: () {
                              _tabController.animateTo(1);
                              _loadUserReadings(idUsuario);
                            },
                            icon: const Icon(Icons.visibility, size: 16),
                            label: const Text('Ver Datos', style: TextStyle(fontSize: 12)),
                          ),
                          if (online)
                            TextButton.icon(
                              onPressed: () => _revokeSession(idUsuario, username),
                              icon: const Icon(Icons.power_settings_new, size: 16, color: Colors.orange),
                              label: const Text('Desconectar', style: TextStyle(fontSize: 12, color: Colors.orange)),
                            ),
                          TextButton.icon(
                            onPressed: () => _toggleUserStatus(idUsuario, activo),
                            icon: Icon(activo ? Icons.block : Icons.check_circle, size: 16, color: activo ? Colors.red : Colors.green),
                            label: Text(activo ? 'Desactivar' : 'Activar', style: TextStyle(fontSize: 12, color: activo ? Colors.red : Colors.green)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
          const SizedBox(height: 60),
        ],
      ),
    );
  }

  Widget _buildReadingsTab() {
    final promedios = _selectedUserData?['promedios'] as Map<String, dynamic>?;
    final lecturas = _selectedUserData?['lecturas'] as List<dynamic>? ?? [];
    final username = _selectedUserData?['username'] ?? 'todos';

    return Column(
      children: [
        // Selector de Usuario
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          color: Colors.white,
          child: Row(
            children: [
              const Icon(Icons.filter_alt, color: AgroTheme.primaryGreen),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: _selectedUserId,
                    isExpanded: true,
                    items: [
                      const DropdownMenuItem(
                        value: 0,
                        child: Text('⭐ Todos los Operadores', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                      ..._users.map((u) {
                        return DropdownMenuItem<int>(
                          value: u['id_usuario'] as int,
                          child: Text('@${u['username']} - ${u['nombre_completo'] ?? 'Sin nombre'} (${u['total_lecturas']} datos)'),
                        );
                      }),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        _loadUserReadings(val);
                      }
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),

        // Promedios
        if (promedios != null)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            color: AgroTheme.backgroundLight,
            child: Row(
              children: [
                Expanded(
                  child: _buildAvgPill('Temp. Promedio', promedios['temp_ambiente'] != null ? '${promedios['temp_ambiente']} °C' : 'N/D', Colors.deepOrange),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildAvgPill('Hum. Suelo Prom.', promedios['humedad_suelo'] != null ? '${promedios['humedad_suelo']} %' : 'N/D', AgroTheme.primaryGreen),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildAvgPill('pH Agua Prom.', promedios['ph_agua'] != null ? '${promedios['ph_agua']}' : 'N/D', Colors.purple),
                ),
              ],
            ),
          ),

        // Lista de lecturas
        Expanded(
          child: _isLoadingUserData
              ? const Center(child: CircularProgressIndicator())
              : lecturas.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.inbox, size: 48, color: Colors.grey.shade400),
                          const SizedBox(height: 8),
                          Text('No hay muestras registradas para @$username.', style: const TextStyle(color: Colors.grey)),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: lecturas.length,
                      itemBuilder: (ctx, idx) {
                        final l = lecturas[idx];
                        final medidoEn = l['medido_en'] != null ? DateTime.tryParse(l['medido_en']) : null;
                        final temp = l['temp_ambiente'];
                        final humSuelo = l['humedad_suelo'];
                        final ph = l['ph_agua'];
                        final lat = l['latitud'];
                        final lon = l['longitud'];
                        final idNodo = l['id_nodo'];

                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          child: Padding(
                            padding: const EdgeInsets.all(12.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('Nodo #$idNodo', style: const TextStyle(fontWeight: FontWeight.bold, color: AgroTheme.primaryGreen)),
                                    if (medidoEn != null)
                                      Text(Formatters.formatDateTime(medidoEn), style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('Temp: ${temp != null ? "$temp °C" : "--"}', style: const TextStyle(fontSize: 12)),
                                    Text('Hum. Suelo: ${humSuelo != null ? "$humSuelo %" : "--"}', style: const TextStyle(fontSize: 12)),
                                    Text('pH: ${ph != null ? "$ph" : "--"}', style: const TextStyle(fontSize: 12)),
                                  ],
                                ),
                                if (lat != null && lon != null) ...[
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      const Icon(Icons.location_on, size: 14, color: Colors.red),
                                      const SizedBox(width: 4),
                                      Text(
                                        'GPS: ${lat.toStringAsFixed(4)}, ${lon.toStringAsFixed(4)}',
                                        style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }

  Widget _buildAvgPill(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 10, color: Colors.grey.shade600), textAlign: TextAlign.center, maxLines: 1),
        ],
      ),
    );
  }

  Widget _buildKpiGrid() {
    final totalUsers = _stats?['total_usuarios'] ?? _users.length;
    final activeSessions = _stats?['sesiones_conectadas'] ?? 0;
    final geoReadings = _stats?['total_muestras_georeferenciadas'] ?? 0;
    final totalNodes = _stats?['total_nodos'] ?? 0;

    return Row(
      children: [
        Expanded(
          child: _buildKpiCard('Usuarios', '$totalUsers', Icons.people, AgroTheme.primaryGreen),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildKpiCard('Conectados', '$activeSessions', Icons.wifi, AgroTheme.statusOnline),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildKpiCard('Muestras GPS', '$geoReadings', Icons.location_on, Colors.deepOrange),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildKpiCard('Nodos', '$totalNodes', Icons.hub, AgroTheme.waterBlue),
        ),
      ],
    );
  }

  Widget _buildKpiCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: color)),
          Text(label, style: TextStyle(fontSize: 10, color: Colors.grey.shade600), textAlign: TextAlign.center, maxLines: 1),
        ],
      ),
    );
  }
}
