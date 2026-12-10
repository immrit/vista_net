import 'package:intl/intl.dart';
import 'package:shamsi_date/shamsi_date.dart';

class PersianUtils {
  PersianUtils._();

  static const _persianDigits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
  static const _arabicDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];

  /// Converts Persian (۰-۹) and Arabic (٠-٩) digits to ASCII English digits (0-9).
  static String toEnglishDigits(String input) {
    var out = input;
    for (var i = 0; i < 10; i++) {
      out = out.replaceAll(_persianDigits[i], '$i');
      out = out.replaceAll(_arabicDigits[i], '$i');
    }
    return out;
  }

  /// Converts ASCII digits (0-9) to Persian digits (۰-۹) for display.
  static String toPersianDigits(String input) {
    final buf = StringBuffer();
    for (final ch in input.runes) {
      if (ch >= 0x30 && ch <= 0x39) {
        buf.write(_persianDigits[ch - 0x30]);
      } else {
        buf.writeCharCode(ch);
      }
    }
    return buf.toString();
  }

  /// Formats a [DateTime] into a local Jalali date string (e.g. `1405/09/14`).
  static String formatJalaliDate(DateTime date, {bool persianDigits = true}) {
    final j = Jalali.fromDateTime(date.toLocal());
    final raw =
        '${j.year}/${j.month.toString().padLeft(2, '0')}/${j.day.toString().padLeft(2, '0')}';
    return persianDigits ? toPersianDigits(raw) : raw;
  }

  /// Formats a [DateTime] into a local Jalali date + time string (e.g. `1405/09/14 - 12:30`).
  static String formatJalaliDateTime(
    DateTime date, {
    bool persianDigits = true,
  }) {
    final local = date.toLocal();
    final j = Jalali.fromDateTime(local);
    final raw =
        '${j.year}/${j.month.toString().padLeft(2, '0')}/${j.day.toString().padLeft(2, '0')} - ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
    return persianDigits ? toPersianDigits(raw) : raw;
  }

  /// Formats a [DateTime] into a relative time label or local Jalali date.
  static String formatRelativeOrJalali(DateTime date) {
    final local = date.toLocal();
    final diff = DateTime.now().difference(local);
    if (diff.inMinutes < 1) return 'لحظاتی پیش';
    if (diff.inMinutes < 60) {
      return '${toPersianDigits(diff.inMinutes.toString())} دقیقه پیش';
    }
    if (diff.inHours < 24 && local.day == DateTime.now().day) {
      return '${toPersianDigits(diff.inHours.toString())} ساعت پیش';
    }
    return formatJalaliDate(local);
  }

  /// Formats monetary amounts consistently in Toman.
  static String formatToman(num amount, {bool withSuffix = true}) {
    final formatted = NumberFormat('#,###', 'en_US').format(amount.round());
    final persian = toPersianDigits(formatted);
    return withSuffix ? '$persian تومان' : persian;
  }

  /// Normalizes a full Arvan S3 URL or bucket-prefixed path into an object key.
  static String normalizeS3ObjectKey(String fileUrl) {
    final trimmed = fileUrl.trim();
    if (trimmed.isEmpty) return '';
    final uri = Uri.tryParse(trimmed);
    if (uri == null || uri.pathSegments.isEmpty) {
      return trimmed.replaceFirst(RegExp(r'^/+'), '');
    }
    final segments = List<String>.from(uri.pathSegments.where((s) => s.isNotEmpty));
    if (segments.isNotEmpty && segments.first == 'vista-net') {
      segments.removeAt(0);
    }
    return segments.join('/');
  }
}
