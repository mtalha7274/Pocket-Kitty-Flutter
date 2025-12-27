import 'package:flutter/material.dart';
import 'package:pet_assistant/config/theme/base.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import 'package:pet_assistant/core/extensions/int.dart';
import 'package:pet_assistant/viewmodels/providers/theme_provider.dart';
import 'package:pet_assistant/widgets/translated_text.dart';
import 'package:provider/provider.dart';

class CommunityFilterChips extends StatelessWidget {
  final List<String> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final double? height;
  final EdgeInsets? padding;

  const CommunityFilterChips({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    this.height,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    late final theme = context.read<ThemeProvider>().baseTheme;
    final content = ListView.separated(
      scrollDirection: Axis.horizontal,
      padding:
          padding ?? EdgeInsets.symmetric(horizontal: AppConstants.gap16Px.w),
      separatorBuilder: (context, index) {
        return SizedBox(width: AppConstants.gap8Px.w);
      },
      itemCount: items.length,
      itemBuilder: (context, index) {
        final isSelected = selectedIndex == index;
        return _buildChip(context, theme, items[index], isSelected, index);
      },
    );

    return Container(
      height: height ?? 54.h,
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: theme.dividerColor),
          top: BorderSide(color: theme.dividerColor),
        ),
      ),
      child: content,
    );
  }

  Widget _buildChip(BuildContext context, BaseTheme theme, String label,
      bool isSelected, int index) {
    return _buildFilledChip(context, theme, label, isSelected, index);
  }

  Widget _buildFilledChip(BuildContext context, BaseTheme theme, String label,
      bool isSelected, int index) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        GestureDetector(
          onTap: () => onSelected(index),
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: AppConstants.gap16Px.w,
              vertical: AppConstants.gap6Px.h,
            ),
            decoration: BoxDecoration(
              color: isSelected ? theme.primary : theme.surface,
              borderRadius: BorderRadius.circular(AppConstants.radius24Px),
              border: Border.all(
                color: isSelected ? Colors.transparent : theme.dividerColor,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: theme.primary.withAlpha(77),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Center(
              child: TranslatedText(
                label,
                style: theme.themeData.textTheme.bodySmall?.copyWith(
                  color: isSelected ? Colors.white : theme.subText,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
