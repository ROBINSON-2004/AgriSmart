import 'package:intl/intl.dart';

class Formatters {
  static final DateFormat _fullDateFormatter = DateFormat('dd/MM/yyyy HH:mm:ss');
  static final DateFormat _shortDateFormatter = DateFormat('dd/MM HH:mm');
  static final DateFormat _dateOnlyFormatter = DateFormat('yyyy-MM-dd');

  static String formatDateTime(DateTime? dateTime) {
    if (dateTime == null) return '--/--/---- --:--';
    return _fullDateFormatter.format(dateTime.toLocal());
  }

  static String formatShortDateTime(DateTime? dateTime) {
    if (dateTime == null) return '--:--';
    return _shortDateFormatter.format(dateTime.toLocal());
  }

  static String formatDateOnly(DateTime? dateTime) {
    if (dateTime == null) return '';
    return _dateOnlyFormatter.format(dateTime.toLocal());
  }

  static String timeAgo(DateTime? dateTime) {
    if (dateTime == null) return 'Sin datos';
    final now = DateTime.now();
    final difference = now.difference(dateTime.toLocal());

    if (difference.inSeconds < 60) {
      return 'Hace ${difference.inSeconds} seg';
    } else if (difference.inMinutes < 60) {
      return 'Hace ${difference.inMinutes} min';
    } else if (difference.inHours < 24) {
      return 'Hace ${difference.inHours} h';
    } else {
      return 'Hace ${difference.inDays} d';
    }
  }

  static String formatMetric(double? value, String unit, {int decimals = 1}) {
    if (value == null) return 'N/D';
    return '${value.toStringAsFixed(decimals)} $unit';
  }
}
