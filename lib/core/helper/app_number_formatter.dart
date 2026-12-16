/// Compact number formatter (count-style). Do NOT use for monetary amounts.
class AppNumberFormatter {
  AppNumberFormatter._();

  static String compact(num? value) {
    if (value == null || value.isNaN || value.isInfinite) {
      return '0';
    }

    final sign = value < 0 ? '-' : '';
    final abs = value.abs();

    if (abs < 1000) {
      return '$sign${abs.toInt()}';
    }

    final double divisor;
    final String suffix;

    if (abs < 1000000) {
      divisor = 1000;
      suffix = 'K';
    } else if (abs < 1000000000) {
      divisor = 1000000;
      suffix = 'M';
    } else {
      divisor = 1000000000;
      suffix = 'B';
    }

    final units = abs / divisor;

    if (units < 10) {
      final tenths = (units * 10).floor();
      final whole = tenths ~/ 10;
      final remainder = tenths % 10;
      if (remainder == 0) {
        return '$sign$whole$suffix';
      } else {
        return '$sign$whole.$remainder$suffix';
      }
    } else {
      final whole = units.floor();
      return '$sign$whole$suffix';
    }
  }
}

extension IntFormattingExtension on int {
  String get compact => AppNumberFormatter.compact(this);
}

extension DoubleFormattingExtension on double {
  String get compact => AppNumberFormatter.compact(this);
}

extension NumberFormattingExtension on num {
  String get compact => AppNumberFormatter.compact(this);
}

// SELF-CHECK (run manually: dart lib/core/helper/app_number_formatter.dart)
// void main() {
//   final cases = {0:  '0', 999: '999', 1000: '1K', 1234: '1.2K', 1999: '1.9K',
//     9999: '9.9K', 10000: '10K', 10500: '10K', 999999: '999K',
//     1000000: '1M', 1250000: '1.2M', -1500: '-1.5K'};
//   cases.forEach((v, e) { final got = v.compact; assert(got == e, '$v: expected $e got $got'); print('$v → $got ✓'); });
// }


