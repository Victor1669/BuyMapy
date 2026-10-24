String formatNumber(double value) {
  if (value == value.roundToDouble()) {
    return value.toInt().toString();
  }
  return value.toStringAsFixed(2).replaceAll('.', ',');
}

String formatMoney(double amount, String currency) {
  final String symbol = currency == 'BRL' ? 'R\$' : currency;
  return '$symbol ${amount.toStringAsFixed(2).replaceAll('.', ',')}';
}

double? parseNumber(String text) {
  return double.tryParse(text.trim().replaceAll(',', '.'));
}

String formatDate(String iso) {
  final DateTime? date = DateTime.tryParse(iso);
  if (date == null) return iso;
  final String day = date.day.toString().padLeft(2, '0');
  final String month = date.month.toString().padLeft(2, '0');
  return '$day/$month/${date.year}';
}
