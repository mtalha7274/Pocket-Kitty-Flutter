import 'package:flutter/material.dart';
import 'package:pet_assistant/config/router/app_router.dart';
import '../../config/theme/base.dart';
import '../../config/theme/fonts.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/view_constants.dart';
import '../../core/extensions/double.dart';
import '../../core/extensions/int.dart';
import '../translated_text.dart';

class CreatePetProfileHeader extends StatelessWidget {
  final BaseTheme theme;

  const CreatePetProfileHeader({
    super.key,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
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
              style: AppFonts.headerTitle(theme),
            ),
          ),
          SizedBox(width: 40.w),
        ],
      ),
    );
  }
}
