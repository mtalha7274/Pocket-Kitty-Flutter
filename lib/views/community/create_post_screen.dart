import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:pet_assistant/config/router/app_router.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/core/constants/view_constants.dart';
import 'package:pet_assistant/core/extensions/context.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import 'package:pet_assistant/core/extensions/int.dart';
import 'package:pet_assistant/widgets/translated_text.dart';
import 'package:pet_assistant/widgets/community_view_widgets.dart';
import 'package:pet_assistant/widgets/custom_app_bar.dart';
import 'package:pet_assistant/widgets/custom_button.dart';

class CreatePostScreen extends StatefulWidget {
  const CreatePostScreen({super.key});

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final TextEditingController _controller = TextEditingController(
      text:
          "Buddy found his new favorite spot in the garden today! He's been watching the butterflies for hours. 🦋🐶");
  final String? _selectedImage =
      "https://lh3.googleusercontent.com/aida-public/AB6AXuABXukHTw8ZS_FB8rVuNl-YMgNO53FnfpppXWjeFLzA8NIcZbAnq0WEgRhIXcLcuv0Y5E2G26hdqLbyezpZ09q04xvsCHbj2k5WQN_xDldOrKVIZPKQP1bcpfvJ6cNE0AYxcFWk_C-cTiIE_yS0dM2OYrAUIxrRJiD994SKLNEsTPX6796Fdgi1YiDYPL1LMeL2OBSas1pQk2AKSJ3zEn2s7lwQWKhQQSa6zfPAKjizT_0R4opGSkfRG_gPUCP-rjo2QeyK8fDpecpG";
  int _selectedChipIndex = 0;

  final List<String> _chips = [
    ViewConstants.cuteMoment,
    ViewConstants.funny,
    ViewConstants.question,
    ViewConstants.lostAndFound,
    ViewConstants.memorial
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.theme.surface,
      body: SafeArea(
        child: Column(
          children: [
            CustomAppBar(
              leftIcon: Icon(
                Icons.close,
                size: 26.d,
                color: context.theme.subText,
              ),
              onLeftTap: () => AppRouter.pop(context),
              rightAction: CustomButton(
                text: ViewConstants.postAction,
                onPressed: () {},
                width: null,
                height: 32.h,
                padding:
                    EdgeInsets.symmetric(horizontal: AppConstants.gap20Px.w),
                borderRadius: BorderRadius.circular(AppConstants.radiusMax),
                textStyle: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: AppConstants.font14Px.f,
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                child: Padding(
                  padding: EdgeInsets.all(AppConstants.gap20Px.w),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildAvatar(context),
                      SizedBox(width: AppConstants.gap12Px.w),
                      Expanded(
                        child: Column(
                          children: [
                            _buildTextField(context),
                            if (_selectedImage != null)
                              _buildImagePreview(context),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            _buildBottomArea(context),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatar(BuildContext context) {
    return Container(
      width: 40.w,
      height: 40.h,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: context.theme.dividerColor),
      ),
      child: ClipOval(
        child: Image.network(
          "https://lh3.googleusercontent.com/aida-public/AB6AXuB-HFQ01rURx3tn-gVtgp5eAEgBLMLWGRpjOkRg4JMfYv9bAhESVA5XlH_zqYojuURuw18T7r0UYE2pU6TUK1lPtLnUlmLt2v3l3ioqZyZSSPhp9EmLNyI4mnTaRolIiz1Fbnv6m6b04ZxDG4Jyh47p8nrmOFL_8IpZUFmgZmHfQ7_2LIRIpxdHXQFIH6KMbfZthBGdUJJwwQdaZnFqfpcXl7EaRge0ZhNEVsQnWhaw4OWlXt3SUf6eifhiTnvKVsakQWIb4Tv-PzSe",
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) =>
              Icon(Icons.person, color: context.theme.subText),
        ),
      ),
    );
  }

  Widget _buildTextField(BuildContext context) {
    return TextField(
      controller: _controller,
      autofocus: true,
      maxLines: null,
      onTapOutside: (event) => FocusScope.of(context).unfocus(),
      style: TextStyle(
        fontSize: AppConstants.font18Px.f,
        color: context.theme.primaryText,
        // height: 1.6,
      ),
      decoration: InputDecoration(
        hintText: ViewConstants.shareYourStoryHint.tr(),
        border: InputBorder.none,
        focusedBorder: InputBorder.none,
        enabledBorder: InputBorder.none,
        errorBorder: InputBorder.none,
        disabledBorder: InputBorder.none,
        contentPadding: EdgeInsets.zero,
      ),
    );
  }

  Widget _buildImagePreview(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(top: AppConstants.gap16Px.h),
      width: double.infinity,
      child: AspectRatio(
        aspectRatio: 4 / 3,
        child: Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppConstants.radius12Px),
                border: Border.all(color: context.theme.dividerColor),
                image: DecorationImage(
                  image: NetworkImage(
                      "https://lh3.googleusercontent.com/aida-public/AB6AXuABXukHTw8ZS_FB8rVuNl-YMgNO53FnfpppXWjeFLzA8NIcZbAnq0WEgRhIXcLcuv0Y5E2G26hdqLbyezpZ09q04xvsCHbj2k5WQN_xDldOrKVIZPKQP1bcpfvJ6cNE0AYxcFWk_C-cTiIE_yS0dM2OYrAUIxrRJiD994SKLNEsTPX6796Fdgi1YiDYPL1LMeL2OBSas1pQk2AKSJ3zEn2s7lwQWKhQQSa6zfPAKjizT_0R4opGSkfRG_gPUCP-rjo2QeyK8fDpecpG"),
                  fit: BoxFit.cover,
                ),
              ),
            ),
            Positioned(
              top: 8.h,
              right: 8.w,
              child: GestureDetector(
                onTap: () {},
                child: Container(
                  padding: EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.black.withAlpha(128),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.close,
                    color: Colors.white,
                    size: 20.d,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomArea(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(
            horizontal: AppConstants.gap20Px.w,
            vertical: AppConstants.gap16Px.h,
          ),
          decoration: BoxDecoration(
            color: context.theme.themeData.brightness == Brightness.dark
                ? context.theme.surface
                : Color(0xFFF9FAFB),
            border: Border(
              top: BorderSide(color: context.theme.dividerColor),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.verified_user_outlined,
                  color: context.theme.subText, size: 22.d),
              SizedBox(width: AppConstants.gap12Px.w),
              Expanded(
                child: TranslatedText(
                  ViewConstants.postReviewWarning,
                  style: TextStyle(
                    fontSize: AppConstants.font14Px.f,
                    fontWeight: FontWeight.w500,
                    color: context.theme.subText,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
        CommunityFilterChips(
          items: _chips,
          selectedIndex: _selectedChipIndex,
          onSelected: (index) => setState(() => _selectedChipIndex = index),
        ),
        Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(
            horizontal: AppConstants.gap12Px.w,
          ),
          decoration: BoxDecoration(
            color: context.theme.surface,
          ),
          child: Row(
            children: [
              IconButton(
                onPressed: () {},
                icon: Icon(Icons.photo_camera,
                    size: 28.d, color: context.theme.primary),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  hoverColor: context.theme.primary.withAlpha(13),
                ),
              ),
              IconButton(
                onPressed: () {},
                icon:
                    Icon(Icons.image, size: 28.d, color: context.theme.primary),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.transparent,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
