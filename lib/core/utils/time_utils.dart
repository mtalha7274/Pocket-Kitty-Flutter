import 'package:easy_localization/easy_localization.dart';
import '../constants/view_constants.dart';

String formatTimeAgo(DateTime dateTime) {
  final now = DateTime.now();
  final difference = now.difference(dateTime);

  if (difference.inDays > 365) {
    final years = (difference.inDays / 365).floor();
    return tr(ViewConstants.yearsAgo, args: [years.toString()]);
  } else if (difference.inDays > 30) {
    final months = (difference.inDays / 30).floor();
    return tr(ViewConstants.monthsAgo, args: [months.toString()]);
  } else if (difference.inDays > 0) {
    return difference.inDays == 1
        ? ViewConstants.yesterday.tr()
        : tr(ViewConstants.daysAgo, args: [difference.inDays.toString()]);
  } else if (difference.inHours > 0) {
    return tr(ViewConstants.hoursAgo, args: [difference.inHours.toString()]);
  } else if (difference.inMinutes > 0) {
    return tr(ViewConstants.minutesAgo,
        args: [difference.inMinutes.toString()]);
  } else {
    return ViewConstants.justNow.tr();
  }
}
