import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/node_provider.dart';
import '../providers/server_config_provider.dart';
import '../utils/agro_theme.dart';
import '../utils/formatters.dart';
import '../widgets/connection_badge.dart';
import '../widgets/error_view.dart';
import 'settings_screen.dart';

class NodesScreen extends StatelessWidget {
  final Function(int) onTabChange;

  const NodesScreen({Key? key, required this.onTabChange}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final serverProv = context.watch<ServerConfigProvider>();
    final nodeProv = context.watch<NodeProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nodos de Campo'),
        actions: [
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
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualizar',
            onPressed: () => nodeProv.fetchNodes(),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => nodeProv.fetchNodes(),
        color: AgroTheme.primaryGreen,
        child: !serverProv.isConnected
            ? ErrorView(
                message: 'Servidor desconectado. Verifique la IP en configuración.',
                onRetry: () => nodeProv.fetchNodes(),
              )
            : nodeProv.isLoading && nodeProv.nodes.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : nodeProv.nodes.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.device_unknown, size: 60, color: Colors.grey.shade400),
                            const SizedBox(height: 12),
                            const Text(
                              'No hay nodos registrados',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Los nuevos nodos se registrarán automáticamente al emitir telemetría.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.grey),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        itemCount: nodeProv.nodes.length,
                        itemBuilder: (context, index) {
                          final node = nodeProv.nodes[index];
                          final isSelected = nodeProv.selectedNode?.idNodo == node.idNodo;

                          return Card(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: isSelected
                                  ? const BorderSide(color: AgroTheme.primaryGreen, width: 1.8)
                                  : BorderSide(color: Colors.grey.shade200),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          node.nombre,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF1E293B),
                                          ),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: (node.activo ? AgroTheme.statusOnline : Colors.grey)
                                              .withOpacity(0.12),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            CircleAvatar(
                                              radius: 4,
                                              backgroundColor:
                                                  node.activo ? AgroTheme.statusOnline : Colors.grey,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              node.activo ? 'ACTIVO' : 'INACTIVO',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.bold,
                                                color: node.activo ? AgroTheme.statusOnline : Colors.grey,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      const Icon(Icons.qr_code, size: 16, color: Colors.grey),
                                      const SizedBox(width: 6),
                                      Text(
                                        'DevEUI: ${node.devEui}',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontFamily: 'monospace',
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      const Icon(Icons.terrain, size: 16, color: AgroTheme.accentSoil),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Parcela: ${node.parcela}',
                                        style: const TextStyle(fontSize: 13, color: Color(0xFF475569)),
                                      ),
                                      const Spacer(),
                                      Text(
                                        'Alta: ${Formatters.formatDateOnly(node.creadoEn)}',
                                        style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      OutlinedButton.icon(
                                        icon: const Icon(Icons.sensors, size: 16),
                                        label: const Text('Monitorear'),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: AgroTheme.primaryGreen,
                                          side: const BorderSide(color: AgroTheme.primaryGreen),
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                        ),
                                        onPressed: () {
                                          nodeProv.selectNode(node);
                                          onTabChange(2); // Ir a Monitoreo
                                        },
                                      ),
                                      const SizedBox(width: 8),
                                      FilledButton.icon(
                                        icon: const Icon(Icons.history, size: 16),
                                        label: const Text('Historial'),
                                        style: FilledButton.styleFrom(
                                          backgroundColor: AgroTheme.primaryGreen,
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                        ),
                                        onPressed: () {
                                          nodeProv.selectNode(node);
                                          onTabChange(3); // Ir a Historial
                                        },
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
      ),
    );
  }
}
