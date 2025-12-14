import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:pet_assistant/core/extensions/context.dart';
import 'package:pet_assistant/core/extensions/int.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/core/constants/view_constants.dart';
import 'package:pet_assistant/widgets/translated_text.dart';

class CustomBottomBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final VoidCallback? onFabTap;

  const CustomBottomBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.onFabTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return Container(
      decoration: BoxDecoration(
        color: theme.surface,
        border: Border(top: BorderSide(color: theme.dividerColor)),
      ),
      child: SafeArea(
        child: Stack(
          clipBehavior: Clip.none,
          fit: StackFit.loose,
          children: [
            SizedBox(
              height: 56.h,
              child: Row(
                children: [
                  Expanded(
                    child: _NavBarItem(
                      icon: Icons.home_filled,
                      label: ViewConstants.home,
                      isSelected: currentIndex == 0,
                      onTap: () => onTap(0),
                    ),
                  ),
                  Expanded(
                    child: _NavBarItem(
                      icon: Icons.monitor_heart,
                      label: ViewConstants.health,
                      isSelected: currentIndex == 1,
                      onTap: () => onTap(1),
                    ),
                  ),
                  Expanded(
                    child: Container(),
                  ),
                  Expanded(
                    child: _NavBarItem(
                      icon: Icons.groups,
                      label: ViewConstants.communities,
                      isSelected: currentIndex == 2,
                      onTap: () => onTap(2),
                    ),
                  ),
                  Expanded(
                    child: _NavBarItem(
                      icon: Icons.person,
                      label: ViewConstants.profile,
                      isSelected: currentIndex == 3,
                      onTap: () => onTap(3),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: -24.h,
              child: Center(
                child: _CenterFabButton(
                  onTap: onFabTap ?? () {},
                ),
              ),
            ),
          ],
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

  const _NavBarItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final color = isSelected ? theme.primary : theme.subText;
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: AppConstants.font24Px.f),
          Gap(AppConstants.gap4Px.h),
          TranslatedText(
            label,
            style: TextStyle(
              fontSize: AppConstants.font10Px.f,
              fontWeight: FontWeight.w500,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _CenterFabButton extends StatelessWidget {
  final VoidCallback onTap;

  const _CenterFabButton({
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999.w),
        child: Container(
          width: 56.w,
          height: 56.w,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: theme.primary,
            border: Border.all(
              color: theme.white,
              width: 4,
            ),
            boxShadow: [
              BoxShadow(
                color: theme.primary.withAlpha(102),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(
            Icons.add,
            color: theme.white,
            size: AppConstants.font32Px.f,
          ),
        ),
      ),
    );
  }
}
