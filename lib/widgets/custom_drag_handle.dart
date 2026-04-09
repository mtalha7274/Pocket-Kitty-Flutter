import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_constants.dart';
import '../core/extensions/double.dart';
import '../core/extensions/int.dart';
import '../viewmodels/providers/theme_provider.dart';

class CustomDragHandle extends StatelessWidget {
  const CustomDragHandle({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.read<ThemeProvider>().baseTheme;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: AppConstants.gap12Px.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            height: 4.h,
            width: 36.w,
            decoration: BoxDecoration(
                color: theme.dividerColor,
                borderRadius: BorderRadius.all(Radius.circular(999))),
          ),
        ],
      ),
    );
  }
}
