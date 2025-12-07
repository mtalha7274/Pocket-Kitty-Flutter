import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:gap/gap.dart';

import 'package:pet_assistant/config/router/app_router.dart';
import '../../core/extensions/context.dart';
import '../../core/extensions/double.dart';
import '../../core/extensions/int.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/view_constants.dart';
import '../../widgets/translated_text.dart';

class CreatePetProfileStep2 extends StatefulWidget {
  const CreatePetProfileStep2({super.key});

  @override
  State<CreatePetProfileStep2> createState() => _CreatePetProfileStep2State();
}

class _CreatePetProfileStep2State extends State<CreatePetProfileStep2> {
  final TextEditingController _conditionsController = TextEditingController();

  @override
  void dispose() {
    _conditionsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: AppConstants.gap20Px.w,
                vertical: AppConstants.gap8Px.h,
              ),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => AppRouter.pop(context),
                    child: Container(
                      width: 40.w,
                      height: 40.h,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.arrow_back_ios_new,
                        color: theme.iconColor,
                        size: 20.w,
                      ),
                    ),
                  ),
                  Expanded(
                    child: TranslatedText(
                      ViewConstants.createPetProfile,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: AppConstants.font18Px.f,
                        fontWeight: FontWeight.bold,
                        color: theme.primaryText,
                      ),
                    ),
                  ),
                  SizedBox(width: 40.w),
                ],
              ),
            ),
            Divider(height: 1.h, color: theme.dividerColor),
            Expanded(
              child: Padding(
                padding: EdgeInsets.all(AppConstants.gap16Px.w),
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: 8.h,
                              decoration: BoxDecoration(
                                color: theme.progressBarActive,
                                borderRadius: BorderRadius.circular(999.r),
                              ),
                            ),
                          ),
                          Gap(AppConstants.gap8Px.w),
                          Expanded(
                              child: Container(
                                  height: 8.h,
                                  decoration: BoxDecoration(
                                      color: theme.progressBarActive,
                                      borderRadius:
                                          BorderRadius.circular(999.r)))),
                          Gap(AppConstants.gap8Px.w),
                          Expanded(
                              child: Container(
                                  height: 8.h,
                                  decoration: BoxDecoration(
                                      color: theme.progressBarActive,
                                      borderRadius:
                                          BorderRadius.circular(999.r)))),
                          Gap(AppConstants.gap8Px.w),
                          Expanded(
                              child: Container(
                                  height: 8.h,
                                  decoration: BoxDecoration(
                                      color: theme
                                          .progressBarActive, // Active for Step 2 based on prompt (or full based on HTML reference)
                                      borderRadius:
                                          BorderRadius.circular(999.r)))),
                          Gap(AppConstants.gap8Px.w),
                          Expanded(
                              child: Container(
                                  height: 8.h,
                                  decoration: BoxDecoration(
                                      color: theme
                                          .progressBarActive, // Active for Step 2 based on prompt (or full based on HTML reference)
                                      borderRadius:
                                          BorderRadius.circular(999.r)))),
                        ],
                      ),
                      Gap(AppConstants.gap24Px.h),
                      SizedBox(
                        width: 320.w,
                        height: 320.h,
                        child: Image.asset(
                          'assets/images/cat_medical_illustration.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                      Gap(AppConstants.gap24Px.h),
                      TranslatedText(
                        ViewConstants.healthConditionsTitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: AppConstants.font24Px.f,
                          fontWeight: FontWeight.bold,
                          color: theme.primaryText,
                        ),
                      ),
                      Gap(AppConstants.gap8Px.h),
                      TranslatedText(
                        ViewConstants.healthConditionsSubtitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: AppConstants.font16Px.f,
                          fontWeight: FontWeight.normal,
                          color: theme.subText,
                        ),
                      ),
                      Gap(AppConstants.gap24Px.h),
                      Container(
                        constraints: BoxConstraints(maxWidth: 384.w),
                        child: TextField(
                          controller: _conditionsController,
                          maxLines: 6,
                          style: TextStyle(
                            color: theme.primaryText,
                            fontSize: AppConstants.font16Px.f,
                          ),
                          decoration: InputDecoration(
                            hintText: ViewConstants.healthConditionsHint.tr(),
                            hintStyle: TextStyle(
                              color: theme.inputHint,
                              fontSize: AppConstants.font16Px.f,
                            ),
                            filled: true,
                            fillColor: theme.inputBackground,
                            contentPadding: EdgeInsets.all(15.w),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12.r),
                              borderSide: BorderSide(
                                color: theme.inputBorder,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12.r),
                              borderSide: BorderSide(
                                color: theme.inputBorder,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12.r),
                              borderSide: BorderSide(
                                color: theme.primary.withOpacity(0.5),
                                width: 2.w,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(AppConstants.gap16Px.w),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {},
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.primary,
                    foregroundColor: theme.onPrimary,
                    padding:
                        EdgeInsets.symmetric(vertical: AppConstants.gap16Px.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 4,
                    shadowColor: theme.buttonShadow,
                    textStyle: TextStyle(
                      fontSize: AppConstants.font16Px.f,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  child: TranslatedText(ViewConstants.completeProfile),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
