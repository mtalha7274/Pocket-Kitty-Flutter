import 'package:flutter/material.dart';
import '../../config/theme/base.dart';
import '../../core/constants/view_constants.dart';
import '../../widgets/translated_text.dart';
import '../../core/extensions/int.dart';

class WeightUnitToggle extends StatefulWidget {
  final BaseTheme theme;
  final bool isLbs;
  final ValueChanged<bool> onToggle;

  const WeightUnitToggle({
    super.key,
    required this.theme,
    required this.isLbs,
    required this.onToggle,
  });

  @override
  State<WeightUnitToggle> createState() => _WeightUnitToggleState();
}

class _WeightUnitToggleState extends State<WeightUnitToggle> {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 100.w,
      height: 36.h,
      decoration: BoxDecoration(
        color: widget.theme.toggleBackground,
        borderRadius: BorderRadius.circular(8.w),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            alignment:
                widget.isLbs ? Alignment.centerLeft : Alignment.centerRight,
            child: Container(
              width: 50.w,
              height: 32.h,
              margin: EdgeInsets.symmetric(horizontal: 2.w),
              decoration: BoxDecoration(
                color: widget.theme.toggleActive,
                borderRadius: BorderRadius.circular(6.w),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 1,
                    offset: const Offset(0, 1),
                  ),
                  BoxShadow(
                    color: Colors.black.withOpacity(0.12),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
            ),
          ),
          Row(
            children: [
              _buildOption(ViewConstants.lbs, true),
              _buildOption(ViewConstants.kg, false),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOption(String text, bool isLbsOption) {
    final isSelected = widget.isLbs == isLbsOption;
    return Expanded(
      child: GestureDetector(
        onTap: () => widget.onToggle(isLbsOption),
        behavior: HitTestBehavior.opaque,
        child: Center(
          child: TranslatedText(
            text,
            style: TextStyle(
              fontSize: 14.f,
              fontWeight: FontWeight.w500,
              color:
                  isSelected ? widget.theme.primaryText : widget.theme.subText,
            ),
          ),
        ),
      ),
    );
  }
}
