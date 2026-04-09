import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_constants.dart';
import '../core/extensions/double.dart';
import '../core/extensions/int.dart';
import '../core/utils/enums.dart';
import '../viewmodels/providers/theme_provider.dart';

class UserTierBadge extends StatelessWidget {
  const UserTierBadge({
    super.key,
    required this.tier,
    this.iconSize,
  });

  final UserTier tier;
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    final theme = context.read<ThemeProvider>().baseTheme;
    final size = iconSize ?? 16.d;

    switch (tier) {
      case UserTier.free:
        return const SizedBox.shrink();
      case UserTier.premium:
        return Padding(
          padding: EdgeInsets.only(left: AppConstants.gap4Px.w),
          child: Icon(
            Icons.verified,
            size: size,
            color: theme.primary,
          ),
        );
      case UserTier.elite:
        return Padding(
          padding: EdgeInsets.only(left: AppConstants.gap4Px.w),
          child: Icon(
            Icons.verified,
            size: size,
            color: theme.eliteTierBadge,
          ),
        );
    }
  }
}
