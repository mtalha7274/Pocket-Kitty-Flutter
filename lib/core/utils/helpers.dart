import 'package:flutter/material.dart';
import 'package:keyboard_actions/keyboard_actions.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/config.dart';
import '../../main.dart';
import '../../viewmodels/providers/info_provider.dart';
import '../constants/app_constants.dart';
import '../constants/view_constants.dart';
import 'ui_utils.dart';

KeyboardActionsConfig keyboardActionbuildConfig(
    BuildContext context, List<FocusNode> nodes) {
  return KeyboardActionsConfig(
    keyboardActionsPlatform: KeyboardActionsPlatform.ALL,
    nextFocus: true,
    actions: nodes
        .map((node) => KeyboardActionsItem(
            focusNode: node,
            displayDoneButton: true,
            displayArrows: nodes.length > 1))
        .toList(),
  );
}

String? encodeQueryParameters(Map<String, String> params) {
  return params.entries
      .map((MapEntry<String, String> e) =>
          '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}')
      .join('&');
}

void contactUs() async {
  final context = navigatorKey.currentContext;
  if (context == null) return;

  final deviceInfo = context.read<InfoProvider>().deviceInfo;
  final Uri emailLaunchUri = Uri(
      query: deviceInfo == null
          ? null
          : encodeQueryParameters({
              'body':
                  'Device: ${deviceInfo.deviceName}\n App Version: ${deviceInfo.appVersion}\n Build Number: ${deviceInfo.buildNumber}\n OS Version: ${deviceInfo.osVersion}\n Country: ${deviceInfo.country}\n\n',
            }),
      scheme: AppConstants.emailScheme,
      path: Config.contactUsEmail);

  try {
    await launchUrl(emailLaunchUri, mode: LaunchMode.externalApplication);
  } catch (e) {
    showToast(ViewConstants.noEmailAppAvailable);
    printLog('contactUs error: $e');
  }
}

void printLog(Object? message, {String prefix = Config.logPrefix}) {
  debugPrint('$prefix ${message ?? ''}');
}

Future<void> openUrl(String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null) {
    printLog('Invalid URL: $url');
    return;
  }

  try {
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      printLog('Could not launch $url');
    }
  } catch (e) {
    printLog('Error launching url: $e');
  }
}

String getCallerFunctionName() {
  final traceLines = StackTrace.current.toString().split('\n');
  final callerLine = traceLines.length > 2 ? traceLines[2] : '';
  final match = RegExp(r'#\d+\s+([^\s]+)').firstMatch(callerLine);
  return match?.group(1) ?? 'unknown_function';
}

double? jsonToDouble(dynamic value) {
  if (value == null) return null;
  if (value is double) return value;
  if (value is int) return value.toDouble();
  if (value is num) return value.toDouble();
  return null;
}
