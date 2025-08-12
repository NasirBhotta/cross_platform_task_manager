import 'package:intl/intl.dart';

class AppDateUtils {
  static String formatShort(DateTime date) {
    return DateFormat.yMMMd().add_jm().format(date);
  }
}
