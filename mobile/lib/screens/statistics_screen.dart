import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/node_model.dart';
import '../models/reading_model.dart';
import '../providers/history_provider.dart';
import '../providers/node_provider.dart';
import '../providers/server_config_provider.dart';
import '../providers/stats_provider.dart';
import '../utils/agro_theme.dart';
import '../widgets/connection_badge.dart';
import '../widgets/error_view.dart';
import 'settings_screen.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({Key? key}) : super(key: key);

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  int _selectedVariableIndex = 0; // 0: Temp, 1: Humedad, 2: pH

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  void _loadData() {
    final selectedNode = context.read<NodeProvider>().selectedNode;
    if (selectedNode != null) {
      context.read<StatsProvider>().fetchStats(selectedNode.idNodo);
      context.read<HistoryProvider>().fetchHistory(selectedNode.idNodo, limit: 30);
    }
  }

  @override
  Widget build(BuildContext context) {
    final serverProv = context.watch<ServerConfigProvider>();
    final nodeProv = context.watch<NodeProvider>();
    final statsProv = context.watch<StatsProvider>();
    final histProv = context.watch<HistoryProvider>();
    final selectedNode = nodeProv.selectedNode;
    final stats = statsProv.stats;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Análisis y Gráficas'),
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
            onPressed: _loadData,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => _loadData(),
        color: AgroTheme.primaryGreen,
        child: !serverProv.isConnected
            ? ErrorView(
                message: 'Servidor desconectado. Verifique la IP en configuración.',
                onRetry: _loadData,
              )
            : nodeProv.nodes.isEmpty
                ? const Center(child: Text('No hay nodos registrados.'))
                : ListView(
                    padding: const EdgeInsets.all(16.0),
                    children: [
                      // Selector de Nodo
                      Card(
                        margin: EdgeInsets.zero,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<NodeModel>(
                              value: selectedNode,
                              isExpanded: true,
                              items: nodeProv.nodes.map((node) {
                                return DropdownMenuItem<NodeModel>(
                                  value: node,
                                  child: Text('${node.nombre} (${node.parcela})'),
                                );
                              }).toList(),
                              onChanged: (NodeModel? newSelection) {
                                if (newSelection != null) {
                                  nodeProv.selectNode(newSelection);
                                  statsProv.fetchStats(newSelection.idNodo);
                                  histProv.fetchHistory(newSelection.idNodo, limit: 30);
                                }
                              },
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Selector de Variable para la Gráfica
                      SegmentedButton<int>(
                        segments: const [
                          ButtonSegment(value: 0, label: Text('Temperatura')),
                          ButtonSegment(value: 1, label: Text('Humedad')),
                          ButtonSegment(value: 2, label: Text('pH Agua')),
                        ],
                        selected: {_selectedVariableIndex},
                        onSelectionChanged: (newSelection) {
                          setState(() {
                            _selectedVariableIndex = newSelection.first;
                          });
                        },
                      ),
                      const SizedBox(height: 16),

                      // Tarjeta con Gráfica FL Chart
                      Card(
                        margin: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _selectedVariableIndex == 0
                                    ? 'Curva de Temperatura (°C)'
                                    : _selectedVariableIndex == 1
                                        ? 'Curva de Humedad (%)'
                                        : 'Comportamiento de pH',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Últimas ${histProv.readings.length} lecturas cronológicas',
                                style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                              ),
                              const SizedBox(height: 24),
                              SizedBox(
                                height: 220,
                                child: histProv.isLoading
                                    ? const Center(child: CircularProgressIndicator())
                                    : histProv.readings.isEmpty
                                        ? const Center(child: Text('Sin datos para graficar'))
                                        : LineChart(_buildChartData(histProv.readings)),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Resumen Estadístico (Min, Max, Avg)
                      const Text(
                        'Resumen Estadístico Agregado',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      const SizedBox(height: 12),
                      if (stats != null) ...[
                        _buildStatCard(
                          'Temperatura Ambiente',
                          stats.metricas['temp_ambiente'],
                          '°C',
                          Colors.deepOrange,
                        ),
                        _buildStatCard(
                          'Humedad de Suelo',
                          stats.metricas['humedad_suelo'],
                          '%',
                          AgroTheme.primaryGreen,
                        ),
                        _buildStatCard(
                          'Humedad Relativa Aire',
                          stats.metricas['humedad_ambiente'],
                          '%',
                          AgroTheme.waterBlue,
                        ),
                        _buildStatCard(
                          'pH del Agua',
                          stats.metricas['ph_agua'],
                          '',
                          Colors.purple,
                        ),
                      ],
                    ],
                  ),
      ),
    );
  }

  LineChartData _buildChartData(List<ReadingModel> readings) {
    final reversed = readings.reversed.toList();
    final spots1 = <FlSpot>[];
    final spots2 = <FlSpot>[];

    for (int i = 0; i < reversed.length; i++) {
      final r = reversed[i];
      if (_selectedVariableIndex == 0) {
        if (r.tempAmbiente != null) spots1.add(FlSpot(i.toDouble(), r.tempAmbiente!));
        if (r.tempTermopar != null) spots2.add(FlSpot(i.toDouble(), r.tempTermopar!));
      } else if (_selectedVariableIndex == 1) {
        if (r.humedadAmbiente != null) spots1.add(FlSpot(i.toDouble(), r.humedadAmbiente!));
        if (r.humedadSuelo != null) spots2.add(FlSpot(i.toDouble(), r.humedadSuelo!));
      } else {
        if (r.phAgua != null) spots1.add(FlSpot(i.toDouble(), r.phAgua!));
      }
    }

    return LineChartData(
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        getDrawingHorizontalLine: (value) => FlLine(color: Colors.grey.shade200, strokeWidth: 1),
      ),
      titlesData: FlTitlesData(
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        bottomTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 38,
            getTitlesWidget: (val, meta) => Text(
              val.toStringAsFixed(0),
              style: TextStyle(color: Colors.grey.shade600, fontSize: 10),
            ),
          ),
        ),
      ),
      borderData: FlBorderData(show: false),
      lineBarsData: [
        LineChartBarData(
          spots: spots1.isNotEmpty ? spots1 : [const FlSpot(0, 0)],
          isCurved: true,
          color: _selectedVariableIndex == 0
              ? Colors.deepOrange
              : _selectedVariableIndex == 1
                  ? AgroTheme.waterBlue
                  : Colors.purple,
          barWidth: 3,
          isStrokeCapRound: true,
          dotData: const FlDotData(show: false),
          belowBarData: BarAreaData(
            show: true,
            color: (_selectedVariableIndex == 0 ? Colors.deepOrange : AgroTheme.waterBlue).withOpacity(0.12),
          ),
        ),
        if (spots2.isNotEmpty)
          LineChartBarData(
            spots: spots2,
            isCurved: true,
            color: _selectedVariableIndex == 0 ? Colors.amber.shade800 : AgroTheme.primaryGreen,
            barWidth: 2.5,
            dotData: const FlDotData(show: false),
          ),
      ],
    );
  }

  Widget _buildStatCard(String title, dynamic metric, String unit, Color color) {
    final min = metric?.min != null ? '${metric.min!.toStringAsFixed(1)} $unit' : 'N/D';
    final max = metric?.max != null ? '${metric.max!.toStringAsFixed(1)} $unit' : 'N/D';
    final avg = metric?.avg != null ? '${metric.avg!.toStringAsFixed(1)} $unit' : 'N/D';

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(radius: 4, backgroundColor: color),
                const SizedBox(width: 8),
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem('Mínimo', min),
                _buildStatItem('Promedio', avg, isBold: true),
                _buildStatItem('Máximo', max),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value, {bool isBold = false}) {
    return Column(
      children: [
        Text(label, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
            color: const Color(0xFF1E293B),
          ),
        ),
      ],
    );
  }
}
