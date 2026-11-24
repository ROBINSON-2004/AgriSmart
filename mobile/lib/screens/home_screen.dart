import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/node_provider.dart';
import '../providers/server_config_provider.dart';
import '../utils/agro_theme.dart';
import '../widgets/connection_badge.dart';
import '../widgets/error_view.dart';
import 'admin_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  final Function(int) onTabChange;

  const HomeScreen({Key? key, required this.onTabChange}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshData();
    });
  }

  Future<void> _refreshData() async {
    final serverProv = context.read<ServerConfigProvider>();
    await serverProv.testConnection();
    if (serverProv.isConnected && mounted) {
      await context.read<NodeProvider>().fetchNodes();
    }
  }

  @override
  Widget build(BuildContext context) {
    final serverProv = context.watch<ServerConfigProvider>();
    final nodeProv = context.watch<NodeProvider>();
    final auth = context.watch<AuthProvider>();
    final user = auth.currentUser;
    final isAdmin = user?.isAdmin ?? false;
    final isConnected = serverProv.isConnected;

    return Scaffold(
      appBar: AppBar(
        title: const Text('AgriSmart Monitor'),
        actions: [
          if (isAdmin)
            IconButton(
              icon: const Icon(Icons.admin_panel_settings, color: Colors.amberAccent),
              tooltip: 'Panel de Administración',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AdminScreen()),
                );
              },
            ),
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: ConnectionBadge(
              state: serverProv.config.state,
              latencyMs: serverProv.config.latencyMs,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                );
              },
            ),
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Configuración',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshData,
        color: AgroTheme.primaryGreen,
        child: !isConnected
            ? SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: SizedBox(
                  height: MediaQuery.of(context).size.height * 0.75,
                  child: ErrorView(
                    message: serverProv.config.lastError ??
                        'No hay comunicación con el servidor local en ${serverProv.config.baseUrl}. Verifique la conexión Wi-Fi.',
                    onRetry: _refreshData,
                  ),
                ),
              )
            : nodeProv.isLoading && nodeProv.nodes.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    padding: const EdgeInsets.all(16.0),
                    children: [
                      // Banner de Estado General
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AgroTheme.primaryGreen, AgroTheme.secondaryGreen],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: AgroTheme.primaryGreen.withOpacity(0.25),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Red Agroambiental LAN',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.white70,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    'IP: ${serverProv.config.host}',
                                    style: const TextStyle(fontSize: 11, color: Colors.white),
                                  ),
                                )
                              ],
                            ),
                            if (user != null) ...[
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.18),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: Colors.white24),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      isAdmin ? Icons.admin_panel_settings : Icons.person,
                                      size: 16,
                                      color: isAdmin ? Colors.amberAccent : Colors.white,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      '${isAdmin ? "ADMINISTRADOR" : "OPERADOR"}: @${user.username}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: isAdmin ? Colors.amberAccent : Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: 10),
                            const Text(
                              'Monitoreo de Parcelas Activo',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Conectado a ${serverProv.config.databaseName ?? "campamento_agro_db"}',
                              style: const TextStyle(fontSize: 12, color: Colors.white70),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Métricas Rápidas de Nodos
                      const Text(
                        'Estado de la Red de Nodos',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _buildSummaryCard(
                              title: 'Nodos Registrados',
                              value: '${nodeProv.totalNodes}',
                              icon: Icons.hub,
                              color: AgroTheme.primaryGreen,
                              onTap: () => widget.onTabChange(1), // Ir a Nodos
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildSummaryCard(
                              title: 'Nodos Activos',
                              value: '${nodeProv.activeNodes}',
                              icon: Icons.check_circle_outline,
                              color: AgroTheme.statusOnline,
                              onTap: () => widget.onTabChange(1),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildSummaryCard(
                              title: 'Inactivos',
                              value: '${nodeProv.inactiveNodes}',
                              icon: Icons.pause_circle_outline,
                              color: AgroTheme.accentSoil,
                              onTap: () => widget.onTabChange(1),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Acciones Rápidas
                      const Text(
                        'Acciones de Campo',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Card(
                        margin: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        child: Column(
                          children: [
                            if (isAdmin) ...[
                              ListTile(
                                leading: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.amber.shade100,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(Icons.admin_panel_settings, color: Colors.amber.shade900, size: 24),
                                ),
                                title: const Row(
                                  children: [
                                    Text('Panel de Administración', style: TextStyle(fontWeight: FontWeight.bold)),
                                    SizedBox(width: 8),
                                    Text('WEB / ADMIN', style: TextStyle(fontSize: 10, color: Colors.amber, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                                subtitle: const Text('Supervisar usuarios, sesiones y telemetría de campo'),
                                trailing: const Icon(Icons.chevron_right, color: Colors.amber),
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(builder: (_) => const AdminScreen()),
                                  );
                                },
                              ),
                              const Divider(height: 1, indent: 64),
                            ],
                            ListTile(
                              leading: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AgroTheme.primaryGreen.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(Icons.sensors, color: AgroTheme.primaryGreen),
                              ),
                              title: const Text('Telemetría en Vivo', style: TextStyle(fontWeight: FontWeight.w600)),
                              subtitle: const Text('Consultar mediciones ambientales actuales de sensores'),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => widget.onTabChange(2), // Monitoreo
                            ),
                            const Divider(height: 1, indent: 64),
                            ListTile(
                              leading: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AgroTheme.waterBlue.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(Icons.history, color: AgroTheme.waterBlue),
                              ),
                              title: const Text('Historial de Mediciones', style: TextStyle(fontWeight: FontWeight.w600)),
                              subtitle: const Text('Revisar datos anteriores y filtrar por fechas'),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => widget.onTabChange(3), // Historial
                            ),
                            const Divider(height: 1, indent: 64),
                            ListTile(
                              leading: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AgroTheme.accentAmber.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(Icons.auto_graph, color: AgroTheme.accentAmber),
                              ),
                              title: const Text('Estadísticas y Gráficas', style: TextStyle(fontWeight: FontWeight.w600)),
                              subtitle: const Text('Curvas de temperatura, humedad de suelo y pH'),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => widget.onTabChange(4), // Estadísticas
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }

  Widget _buildSummaryCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
