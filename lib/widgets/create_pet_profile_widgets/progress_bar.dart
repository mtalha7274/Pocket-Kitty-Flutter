import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import '../../config/theme/base.dart';
import '../../core/constants/app_constants.dart';
import '../../core/extensions/double.dart';
import '../../core/extensions/int.dart';

class CreatePetProfileProgressBar extends StatelessWidget {
  final BaseTheme theme;
  final int currentStep;
  final int totalSteps;

  const CreatePetProfileProgressBar({
    super.key,
    required this.theme,
    required this.currentStep,
    this.totalSteps = 6,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(totalSteps * 2 - 1, (index) {
        if (index.isOdd) {
          return Gap(AppConstants.gap8Px.w);
        }
        final stepIndex = index ~/ 2;
        return Expanded(
          child: Container(
            height: 8.h,
            decoration: BoxDecoration(
              color: stepIndex < currentStep
                  ? theme.progressBarActive
                  : theme.progressBarInactive,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        );
      }),
    );
  }
}
