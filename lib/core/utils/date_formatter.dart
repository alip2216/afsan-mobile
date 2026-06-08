import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';

class DateFormatter {
  static Future<void> init() async {
    await initializeDateFormatting('id_ID', null);
  }

  static String formatFullDate(DateTime date) {
    try {
      return DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(date);
    } catch (_) {
      // Fallback in case localization formatting fails
      final days = ['Minggu', 'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu'];
      final months = [
        'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
        'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
      ];
      return '${days[date.weekday % 7]}, ${date.day} ${months[date.month - 1]} ${date.year}';
    }
  }

  static String formatTime(String time24) {
    // E.g. input "07:00" or "13:00:00" -> output "07:00 WIB"
    try {
      final parts = time24.split(':');
      if (parts.length >= 2) {
        return '${parts[0]}:${parts[1]} WIB';
      }
      return '$time24 WIB';
    } catch (_) {
      return time24;
    }
  }

  static String formatVisitDateString(String dateString) {
    try {
      final parsed = DateTime.parse(dateString);
      return formatFullDate(parsed);
    } catch (_) {
      return dateString;
    }
  }
}
