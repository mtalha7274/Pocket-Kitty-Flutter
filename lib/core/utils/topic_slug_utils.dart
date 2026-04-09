String topicSlugFromDisplayName(String input) {
  final trimmed = input.trim();
  if (trimmed.isEmpty) {
    return '';
  }
  final words = trimmed
      .split(RegExp(r'\s+'))
      .map((w) => w.trim())
      .where((w) => w.isNotEmpty)
      .map((w) => w.toLowerCase())
      .toList();
  if (words.isEmpty) {
    return '';
  }
  return words.join('-');
}
