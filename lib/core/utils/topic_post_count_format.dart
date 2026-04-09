String formatTopicPostCountValue(int n) {
  if (n < 1000) {
    return n.toString();
  }
  final k = n / 1000;
  if (k == k.truncateToDouble()) {
    return '${k.toInt()}k';
  }
  return '${k.toStringAsFixed(1)}k';
}
