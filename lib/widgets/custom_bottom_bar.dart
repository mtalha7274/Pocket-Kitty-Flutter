import 'package:flutter/material.dart';
import 'package:pet_assistant/core/constants/view_constants.dart';
import 'package:pet_assistant/core/extensions/int.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/widgets/profile_avatar.dart';
import 'package:pet_assistant/widgets/translated_text.dart';
import 'package:provider/provider.dart';

import '../viewmodels/providers/theme_provider.dart';

class CustomBottomBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final String? profileAvatarUrl;

  const CustomBottomBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.profileAvatarUrl,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.read<ThemeProvider>().baseTheme;
    return Container(
      decoration: BoxDecoration(
        color: theme.surface,
        border: Border(top: BorderSide(color: theme.dividerColor)),
      ),
      child: SafeArea(
        child: SizedBox(
          height: 58.h,
          child: Row(
            children: [
              Expanded(
                child: _NavBarItem(
                  icon: Icons.groups_outlined,
                  label: ViewConstants.communityFeedTab,
                  isSelected: currentIndex == 0,
                  onTap: () => onTap(0),
                ),
              ),
              Expanded(
                child: _NavBarItem(
                  icon: Icons.health_and_safety_outlined,
                  label: ViewConstants.health,
                  isSelected: currentIndex == 1,
                  onTap: () => onTap(1),
                ),
              ),
              Expanded(
                child: _NavBarItem(
                  icon: Icons.person,
                  label: ViewConstants.profile,
                  isSelected: currentIndex == 2,
                  iconWidget: _ProfileTabAvatar(
                    url: profileAvatarUrl,
                    isSelected: currentIndex == 2,
                  ),
                  onTap: () => onTap(2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavBarItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final Widget? iconWidget;

  const _NavBarItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.iconWidget,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.read<ThemeProvider>().baseTheme;
    final color = isSelected ? theme.primary : theme.subText;
    return InkWell(
      onTap: onTap,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            iconWidget ??
                Icon(icon, color: color, size: AppConstants.font22Px.f),
            SizedBox(height: AppConstants.gap2Px.h),
            TranslatedText(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: AppConstants.font10Px.f,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileTabAvatar extends StatelessWidget {
  final String? url;
  final bool isSelected;

  const _ProfileTabAvatar({
    required this.url,
    required this.isSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.read<ThemeProvider>().baseTheme;
    return Container(
      width: 26.d,
      height: 26.d,
      padding: EdgeInsets.all(1.5.d),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: isSelected ? theme.primary : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: ProfileAvatar(
        url: url,
        size: 22.d,
      ),
    );
  }
}
