import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/node_model.dart';
import '../models/reading_model.dart';
import '../providers/auth_provider.dart';
import '../providers/monitoring_provider.dart';
import '../providers/node_provider.dart';
import '../providers/server_config_provider.dart';
import '../utils/agro_theme.dart';
import '../utils/formatters.dart';
import '../widgets/connection_badge.dart';
import '../widgets/error_view.dart';
import '../widgets/metric_card.dart';
import 'settings_screen.dart';

class MonitoringScreen extends StatefulWidget {
  const MonitoringScreen({Key? key}) : super(key: key);

  @override
  State<MonitoringScreen> createState() => _MonitoringScreenState();
}

class _MonitoringScreenState extends State<MonitoringScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadTelemetry();
    });
  }

  void _loadTelemetry() {
    final selectedNode = context.read<NodeProvider>().selectedNode;
    if (selectedNode != null) {
      context.read<MonitoringProvider>().fetchLatestReading(selectedNode.idNodo);
    }
  }

  @override
  Widget build(BuildContext context) {
    final serverProv = context.watch<ServerConfigProvider>();
    final nodeProv = context.watch<NodeProvider>();
    final monProv = context.watch<MonitoringProvider>();
    final selectedNode = nodeProv.selectedNode;
    final reading = monProv.latestReading;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Monitoreo en Vivo'),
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
            tooltip: 'Actualizar Telemetría',
            onPressed: _loadTelemetry,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => _loadTelemetry(),
        color: AgroTheme.primaryGreen,
        child: !serverProv.isConnected
            ? ErrorView(
                message: 'Servidor desconectado. Verifique la IP en configuración.',
                onRetry: _loadTelemetry,
              )
            : nodeProv.nodes.isEmpty
                ? const Center(child: Text('No hay nodos disponibles para monitorear.'))
                : ListView(
                    padding: const EdgeInsets.all(16.0),
                    children: [
                      // Selector de Nodo
                      Card(
                        margin: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          child: Row(
                            children: [
                              const Icon(Icons.hub, color: AgroTheme.primaryGreen),
                              const SizedBox(width: 12),
                              Expanded(
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<NodeModel>(
                                    value: selectedNode,
                                    isExpanded: true,
                                    items: nodeProv.nodes.map((node) {
                                      return DropdownMenuItem<NodeModel>(
                                        value: node,
                                        child: Text(
                                          '${node.nombre} (${node.parcela})',
                                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      );
                                    }).toList(),
                                    onChanged: (NodeModel? newSelection) {
                                      if (newSelection != null) {
                                        nodeProv.selectNode(newSelection);
                                        monProv.fetchLatestReading(newSelection.idNodo);
                                      }
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Barra de Tiempos: Medición real vs Recepción Servidor
                      if (reading != null)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.access_time, size: 16, color: AgroTheme.secondaryGreen),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Muestreo en sensor: ${Formatters.formatDateTime(reading.medidoEn)} (${Formatters.timeAgo(reading.medidoEn)})',
                                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                                    ),
                                    Text(
                                      'Llegada a servidor: ${Formatters.formatDateTime(reading.registradoEn)}',
                                      style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                                    ),
                                  ],
                                ),
                              ),
                              if (reading.fCnt != null)
                                Chip(
                                  label: Text('FCnt: ${reading.fCnt}', style: const TextStyle(fontSize: 10)),
                                  padding: EdgeInsets.zero,
                                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 16),

                      if (monProv.isLoading && reading == null)
                        const Center(child: Padding(
                          padding: EdgeInsets.all(40.0),
                          child: CircularProgressIndicator(),
                        ))
                      else if (reading == null)
                        Card(
                          margin: EdgeInsets.zero,
                          child: Padding(
                            padding: const EdgeInsets.all(32.0),
                            child: Column(
                              children: [
                                Icon(Icons.sensors_off, size: 48, color: Colors.grey.shade400),
                                const SizedBox(height: 12),
                                const Text(
                                  'Sin lecturas registradas para este nodo',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Esperando el primer paquete de telemetría emitido por el ESP32.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontSize: 12, color: Colors.grey),
                                )
                              ],
                            ),
                          ),
                        )
                      else ...[
                        // Grid de Tarjetas de Sensores
                        GridView.count(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          children: [
                            MetricCard(
                              title: 'Temp. Ambiente',
                              value: reading.tempAmbiente != null
                                  ? reading.tempAmbiente!.toStringAsFixed(1)
                                  : 'N/D',
                              unit: '°C',
                              icon: Icons.thermostat,
                              accentColor: Colors.deepOrange,
                              subtitle: 'Sensor ambiental',
                            ),
                            MetricCard(
                              title: 'Humedad Aire',
                              value: reading.humedadAmbiente != null
                                  ? reading.humedadAmbiente!.toStringAsFixed(1)
                                  : 'N/D',
                              unit: '%',
                              icon: Icons.water_drop,
                              accentColor: AgroTheme.waterBlue,
                              subtitle: 'Humedad relativa',
                            ),
                            MetricCard(
                              title: 'Temp. Termopar',
                              value: reading.tempTermopar != null
                                  ? reading.tempTermopar!.toStringAsFixed(1)
                                  : 'N/D',
                              unit: '°C',
                              icon: Icons.device_thermostat,
                              accentColor: Colors.amber.shade800,
                              subtitle: 'Sonda de suelo/planta',
                            ),
                            MetricCard(
                              title: 'Humedad de Suelo',
                              value: reading.humedadSuelo != null
                                  ? reading.humedadSuelo!.toStringAsFixed(1)
                                  : 'N/D',
                              unit: '%',
                              icon: Icons.grass,
                              accentColor: AgroTheme.primaryGreen,
                              subtitle: 'Sonda capacitiva/RS485',
                            ),
                            MetricCard(
                              title: 'pH del Agua',
                              value: reading.phAgua != null
                                  ? reading.phAgua!.toStringAsFixed(2)
                                  : 'N/D',
                              unit: '',
                              icon: Icons.science,
                              accentColor: Colors.purple,
                              subtitle: 'Solución de riego',
                            ),
                            MetricCard(
                              title: 'Batería Nodo',
                              value: reading.bateriaVoltaje != null
                                  ? reading.bateriaVoltaje!.toStringAsFixed(2)
                                  : 'N/D',
                              unit: 'V',
                              icon: Icons.battery_charging_full,
                              accentColor: AgroTheme.statusOnline,
                              subtitle: 'Alimentación ESP32',
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Métricas de Radio LoRaWAN
                        Card(
                          margin: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Row(
                                  children: [
                                    Icon(Icons.wifi_tethering, color: AgroTheme.primaryGreen, size: 20),
                                    SizedBox(width: 8),
                                    Text(
                                      'Calidad de Enlace LoRaWAN',
                                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _buildRadioMetric(
                                        'RSSI',
                                        reading.rssi != null ? '${reading.rssi!.toStringAsFixed(0)} dBm' : 'N/D',
                                        Icons.signal_cellular_alt,
                                      ),
                                    ),
                                    Expanded(
                                      child: _buildRadioMetric(
                                        'SNR',
                                        reading.snr != null ? '${reading.snr!.toStringAsFixed(1)} dB' : 'N/D',
                                        Icons.graphic_eq,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
      ),
      floatingActionButton: reading == null || selectedNode == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _showSaveSampleDialog(context, selectedNode, reading),
              backgroundColor: AgroTheme.primaryGreen,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_location_alt),
              label: const Text('Guardar Muestra con GPS', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
    );
  }

  Future<void> _showSaveSampleDialog(
    BuildContext context,
    NodeModel node,
    ReadingModel reading,
  ) async {
    final auth = context.read<AuthProvider>();
    final user = auth.currentUser;
    final username = user?.username ?? 'Operador';

    // Obtener GPS con soporte satelital Android 13
    final pos = await auth.locationService.getCurrentPosition();

    if (!context.mounted) return;

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(Icons.add_location_alt, color: AgroTheme.primaryGreen),
              SizedBox(width: 8),
              Expanded(
                child: Text('Registrar Muestra en Campo', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Operador: @$username (${user?.nombreCompleto ?? "Técnico"})', style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text('Parcela: ${node.nombre} (${node.parcela})', style: const TextStyle(color: Colors.black87)),
              const Divider(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Temp: ${reading.tempAmbiente?.toStringAsFixed(1) ?? "--"} °C'),
                  Text('Hum. Suelo: ${reading.humedadSuelo?.toStringAsFixed(1) ?? "--"} %'),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('pH: ${reading.phAgua?.toStringAsFixed(2) ?? "--"}'),
                  Text('Batería: ${reading.bateriaVoltaje?.toStringAsFixed(2) ?? "--"} V'),
                ],
              ),
              const Divider(height: 20),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: pos != null ? Colors.green.shade50 : Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: pos != null ? Colors.green.shade200 : Colors.amber.shade300),
                ),
                child: Row(
                  children: [
                    Icon(pos != null ? Icons.gps_fixed : Icons.gps_not_fixed, color: pos != null ? Colors.green.shade700 : Colors.amber.shade800, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        pos != null
                            ? 'GPS Satelital: ${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)} (±${pos.accuracy.toStringAsFixed(0)}m)'
                            : 'Buscando satélites GPS... Si estás en interior se registrará sin coordenadas.',
                        style: TextStyle(fontSize: 12, color: pos != null ? Colors.green.shade900 : Colors.amber.shade900),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(ctx);
                try {
                  final serverProv = context.read<ServerConfigProvider>();
                  await serverProv.apiService.submitManualReading(
                    idNodo: node.idNodo,
                    latitud: pos?.latitude,
                    longitud: pos?.longitude,
                    precision: pos?.accuracy,
                    tempAmbiente: reading.tempAmbiente,
                    humedadAmbiente: reading.humedadAmbiente,
                    tempTermopar: reading.tempTermopar,
                    humedadSuelo: reading.humedadSuelo,
                    phAgua: reading.phAgua,
                    bateriaVoltaje: reading.bateriaVoltaje,
                  );

                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('✅ Muestra registrada exitosamente por @$username con GPS'),
                        backgroundColor: AgroTheme.statusOnline,
                      ),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Error al guardar muestra: $e'),
                        backgroundColor: AgroTheme.statusOffline,
                      ),
                    );
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AgroTheme.primaryGreen,
                foregroundColor: Colors.white,
              ),
              child: const Text('Guardar Muestra'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildRadioMetric(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: Colors.grey.shade600),
              const SizedBox(width: 6),
              Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
          ),
        ],
      ),
    );
  }
}
