import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/node_model.dart';
import '../providers/history_provider.dart';
import '../providers/node_provider.dart';
import '../providers/server_config_provider.dart';
import '../utils/agro_theme.dart';
import '../utils/formatters.dart';
import '../widgets/connection_badge.dart';
import '../widgets/error_view.dart';
import 'settings_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({Key? key}) : super(key: key);

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadHistory();
    });
  }

  void _loadHistory() {
    final selectedNode = context.read<NodeProvider>().selectedNode;
    if (selectedNode != null) {
      context.read<HistoryProvider>().fetchHistory(selectedNode.idNodo);
    }
  }

  Future<void> _pickDateRange() async {
    final historyProv = context.read<HistoryProvider>();
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: now.subtract(const Duration(days: 90)),
      lastDate: now,
      initialDateRange: historyProv.fechaDesde != null && historyProv.fechaHasta != null
          ? DateTimeRange(start: historyProv.fechaDesde!, end: historyProv.fechaHasta!)
          : null,
      builder: (context, child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: const ColorScheme.light(
              primary: AgroTheme.primaryGreen,
              onPrimary: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      historyProv.setDateFilters(picked.start, picked.end.add(const Duration(hours: 23, minutes: 59)));
      _loadHistory();
    }
  }

  void _clearDateRange() {
    context.read<HistoryProvider>().setDateFilters(null, null);
    _loadHistory();
  }

  @override
  Widget build(BuildContext context) {
    final serverProv = context.watch<ServerConfigProvider>();
    final nodeProv = context.watch<NodeProvider>();
    final histProv = context.watch<HistoryProvider>();
    final selectedNode = nodeProv.selectedNode;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Historial de Mediciones'),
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
            onPressed: _loadHistory,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => _loadHistory(),
        color: AgroTheme.primaryGreen,
        child: !serverProv.isConnected
            ? ErrorView(
                message: 'Servidor desconectado. Verifique la IP en configuración.',
                onRetry: _loadHistory,
              )
            : nodeProv.nodes.isEmpty
                ? const Center(child: Text('No hay nodos registrados.'))
                : Column(
                    children: [
                      // Panel Superior de Filtros
                      Container(
                        padding: const EdgeInsets.all(12),
                        color: Colors.white,
                        child: Column(
                          children: [
                            // Selector de Nodo
                            Row(
                              children: [
                                const Icon(Icons.hub, color: AgroTheme.primaryGreen, size: 20),
                                const SizedBox(width: 8),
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
                                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                          ),
                                        );
                                      }).toList(),
                                      onChanged: (NodeModel? newSelection) {
                                        if (newSelection != null) {
                                          nodeProv.selectNode(newSelection);
                                          histProv.fetchHistory(newSelection.idNodo);
                                        }
                                      },
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 12),
                            // Filtro de Fechas
                            Row(
                              children: [
                                OutlinedButton.icon(
                                  icon: const Icon(Icons.calendar_today, size: 14),
                                  label: Text(
                                    histProv.fechaDesde != null
                                        ? '${Formatters.formatDateOnly(histProv.fechaDesde)} a ${Formatters.formatDateOnly(histProv.fechaHasta)}'
                                        : 'Filtrar por Fechas',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AgroTheme.primaryGreen,
                                    side: const BorderSide(color: AgroTheme.primaryGreen),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  ),
                                  onPressed: _pickDateRange,
                                ),
                                if (histProv.fechaDesde != null) ...[
                                  const SizedBox(width: 8),
                                  IconButton(
                                    icon: const Icon(Icons.clear, size: 18),
                                    tooltip: 'Quitar filtro',
                                    onPressed: _clearDateRange,
                                  ),
                                ],
                                const Spacer(),
                                Text(
                                  '${histProv.readings.length} registros',
                                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1),

                      // Lista de Mediciones Históricas
                      Expanded(
                        child: histProv.isLoading
                            ? const Center(child: CircularProgressIndicator())
                            : histProv.readings.isEmpty
                                ? Center(
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.history_toggle_off, size: 48, color: Colors.grey.shade400),
                                        const SizedBox(height: 8),
                                        const Text('No se encontraron lecturas en este período.'),
                                      ],
                                    ),
                                  )
                                : ListView.builder(
                                    padding: const EdgeInsets.all(12),
                                    itemCount: histProv.readings.length,
                                    itemBuilder: (context, index) {
                                      final r = histProv.readings[index];
                                      return Card(
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(14),
                                          side: BorderSide(color: Colors.grey.shade200),
                                        ),
                                        margin: const EdgeInsets.only(bottom: 10),
                                        child: Padding(
                                          padding: const EdgeInsets.all(14.0),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                children: [
                                                  Row(
                                                    children: [
                                                      const Icon(Icons.access_time, size: 14, color: Colors.grey),
                                                      const SizedBox(width: 4),
                                                      Text(
                                                        Formatters.formatDateTime(r.medidoEn),
                                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                                      ),
                                                    ],
                                                  ),
                                                  if (r.fCnt != null)
                                                    Text(
                                                      'Trama #${r.fCnt}',
                                                      style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                                                    ),
                                                ],
                                              ),
                                              const SizedBox(height: 10),
                                              Wrap(
                                                spacing: 12,
                                                runSpacing: 8,
                                                children: [
                                                  _buildMetricChip(
                                                    'T. Aire',
                                                    r.tempAmbiente != null ? '${r.tempAmbiente!.toStringAsFixed(1)} °C' : 'N/D',
                                                    Colors.deepOrange,
                                                  ),
                                                  _buildMetricChip(
                                                    'H. Aire',
                                                    r.humedadAmbiente != null ? '${r.humedadAmbiente!.toStringAsFixed(1)} %' : 'N/D',
                                                    AgroTheme.waterBlue,
                                                  ),
                                                  _buildMetricChip(
                                                    'T. Suelo',
                                                    r.tempTermopar != null ? '${r.tempTermopar!.toStringAsFixed(1)} °C' : 'N/D',
                                                    Colors.amber.shade800,
                                                  ),
                                                  _buildMetricChip(
                                                    'H. Suelo',
                                                    r.humedadSuelo != null ? '${r.humedadSuelo!.toStringAsFixed(1)} %' : 'N/D',
                                                    AgroTheme.primaryGreen,
                                                  ),
                                                  _buildMetricChip(
                                                    'pH',
                                                    r.phAgua != null ? r.phAgua!.toStringAsFixed(2) : 'N/D',
                                                    Colors.purple,
                                                  ),
                                                  if (r.bateriaVoltaje != null)
                                                    _buildMetricChip(
                                                      'Batería',
                                                      '${r.bateriaVoltaje!.toStringAsFixed(2)} V',
                                                      Colors.teal,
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
                    ],
                  ),
      ),
    );
  }

  Widget _buildMetricChip(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        '$label: $value',
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color),
      ),
    );
  }
}
