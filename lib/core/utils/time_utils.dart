String formatTimeAgo(DateTime dateTime) {
  final now = DateTime.now();
  final difference = now.difference(dateTime);

  if (difference.inDays > 365) {
    final years = (difference.inDays / 365).floor();
    return years == 1 ? '1 year ago' : '$years years ago';
  } else if (difference.inDays > 30) {
    final months = (difference.inDays / 30).floor();
    return months == 1 ? '1 month ago' : '$months months ago';
  } else if (difference.inDays > 0) {
    return difference.inDays == 1
        ? 'Yesterday'
        : '${difference.inDays} days ago';
  } else if (difference.inHours > 0) {
    return difference.inHours == 1 ? '1h ago' : '${difference.inHours}h ago';
  } else if (difference.inMinutes > 0) {
    return difference.inMinutes == 1
        ? '1m ago'
        : '${difference.inMinutes}m ago';
  } else {
    return 'Just now';
  }
}
