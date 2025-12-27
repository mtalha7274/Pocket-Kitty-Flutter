import 'package:flutter/material.dart';
import 'package:pet_assistant/core/extensions/int.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:provider/provider.dart';

import '../viewmodels/providers/theme_provider.dart';

class CustomBottomBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const CustomBottomBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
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
          height: 44.h,
          child: Row(
            children: [
              Expanded(
                child: _NavBarItem(
                  icon: Icons.home_filled,
                  isSelected: currentIndex == 0,
                  onTap: () => onTap(0),
                ),
              ),
              Expanded(
                child: _NavBarItem(
                  icon: Icons.monitor_heart,
                  isSelected: currentIndex == 1,
                  onTap: () => onTap(1),
                ),
              ),
              Expanded(
                child: _NavBarItem(
                  icon: Icons.notifications,
                  isSelected: currentIndex == 2,
                  onTap: () => onTap(2),
                ),
              ),
              Expanded(
                child: _NavBarItem(
                  icon: Icons.groups,
                  isSelected: currentIndex == 3,
                  onTap: () => onTap(3),
                ),
              ),
              Expanded(
                child: _NavBarItem(
                  icon: Icons.person,
                  isSelected: currentIndex == 4,
                  onTap: () => onTap(4),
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
  final bool isSelected;
  final VoidCallback onTap;

  const _NavBarItem({
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.read<ThemeProvider>().baseTheme;
    final color = isSelected ? theme.primary : theme.subText;
    return InkWell(
      onTap: onTap,
      child: Center(
        child: Icon(icon, color: color, size: AppConstants.font24Px.f),
      ),
    );
  }
}
