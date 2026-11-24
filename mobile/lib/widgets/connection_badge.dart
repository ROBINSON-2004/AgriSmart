import 'package:flutter/material.dart';
import '../models/server_config_model.dart';
import '../utils/agro_theme.dart';

class ConnectionBadge extends StatelessWidget {
  final ConnectionStateEnum state;
  final int? latencyMs;
  final VoidCallback? onTap;

  const ConnectionBadge({
    Key? key,
    required this.state,
    this.latencyMs,
    this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    Color bg;
    String text;
    IconData icon;

    switch (state) {
      case ConnectionStateEnum.connected:
        bg = AgroTheme.statusOnline;
        text = latencyMs != null ? 'En línea (${latencyMs}ms)' : 'En línea';
        icon = Icons.wifi;
        break;
      case ConnectionStateEnum.testing:
        bg = AgroTheme.statusTesting;
        text = 'Comprobando...';
        icon = Icons.wifi_find;
        break;
      case ConnectionStateEnum.disconnected:
        bg = AgroTheme.statusOffline;
        text = 'Desconectado';
        icon = Icons.wifi_off;
        break;
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: bg.withOpacity(0.18),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: bg, width: 1.2),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: bg),
            const SizedBox(width: 5),
            Text(
              text,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: bg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
