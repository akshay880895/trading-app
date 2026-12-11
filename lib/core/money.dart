/// Rupees stored as integer paise so order math never uses binary floating point.
class Money implements Comparable<Money> {
  const Money(this.paise);

  static const zero = Money(0);

  final int paise;

  Money operator +(Money other) => Money(paise + other.paise);

  Money operator -(Money other) => Money(paise - other.paise);

  Money operator *(int quantity) => Money(paise * quantity);

  Money operator -() => Money(-paise);

  bool operator >(Money other) => paise > other.paise;

  bool operator <(Money other) => paise < other.paise;

  bool operator >=(Money other) => paise >= other.paise;

  bool operator <=(Money other) => paise <= other.paise;

  @override
  int compareTo(Money other) => paise.compareTo(other.paise);

  @override
  bool operator ==(Object other) => other is Money && other.paise == paise;

  @override
  int get hashCode => paise.hashCode;

  @override
  String toString() => 'Money($paise paise)';
}

/// Half away from zero, so 2.5 paise rounds to 3 and -2.5 rounds to -3.
int roundedDiv(int numerator, int denominator) {
  if (denominator == 0) {
    throw ArgumentError.value(
      denominator,
      'denominator',
      'Cannot divide by zero',
    );
  }
  final negative = (numerator < 0) != (denominator < 0);
  final quotient =
      (numerator.abs() + denominator.abs() ~/ 2) ~/ denominator.abs();
  return negative ? -quotient : quotient;
}

String formatMoney(Money money, {bool signed = false}) {
  final negative = money.paise < 0;
  final absolute = money.paise.abs();
  final rupees = _groupIndian(absolute ~/ 100);
  final fraction = (absolute % 100).toString().padLeft(2, '0');
  final body = '₹$rupees.$fraction';
  if (negative) return '-$body';
  if (signed && money.paise > 0) return '+$body';
  return body;
}

/// [hundredths] is a percentage with two decimal places. 1234 is 12.34%.
String formatPercent(int hundredths) {
  final negative = hundredths < 0;
  final absolute = hundredths.abs();
  final whole = absolute ~/ 100;
  final fraction = (absolute % 100).toString().padLeft(2, '0');
  if (hundredths == 0) return '0.00%';
  return '${negative ? '-' : '+'}$whole.$fraction%';
}

String formatTimestamp(DateTime value) {
  final local = value.toLocal();
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '${local.day} ${months[local.month - 1]} ${local.year}, $hour:$minute';
}

String _groupIndian(int value) {
  final digits = value.toString();
  if (digits.length <= 3) return digits;
  final tail = digits.substring(digits.length - 3);
  final groups = <String>[];
  var rest = digits.substring(0, digits.length - 3);
  while (rest.length > 2) {
    groups.add(rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) groups.add(rest);
  return '${groups.reversed.join(',')},$tail';
}
