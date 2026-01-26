import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/core/constants/view_constants.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import 'package:pet_assistant/core/extensions/int.dart';
import 'package:pet_assistant/widgets/translated_text.dart';
import 'package:pet_assistant/widgets/community_view_widgets.dart';
import 'package:pet_assistant/widgets/custom_app_bar.dart';
import 'package:pet_assistant/widgets/custom_button.dart';
import 'package:provider/provider.dart';

import '../../config/router/app_routes.dart';
import '../../config/router/app_router.dart';
import '../../config/theme/base.dart';
import '../../core/resources/data_state.dart';
import '../../injection_container.dart';
import '../../models/post_models.dart';
import '../../viewmodels/create_post_view_model.dart';
import '../../viewmodels/providers/theme_provider.dart';
import '../mixins/image_picker.dart';

class CreatePostScreen extends StatefulWidget {
  const CreatePostScreen({super.key});

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen>
    with ImagePickerMixin {
  late final CreatePostViewModel _viewModel;
  final TextEditingController _controller = TextEditingController();
  final List<XFile> _selectedImages = [];
  int _selectedChipIndex = 0;

  final List<String> _chips = [
    ViewConstants.cuteMoment,
    ViewConstants.funny,
    ViewConstants.question,
    ViewConstants.lostAndFound,
    ViewConstants.memorial
  ];

  @override
  void initState() {
    super.initState();
    _viewModel = sl<CreatePostViewModel>();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  PostTopic _getTopicFromChipIndex(int index) {
    switch (index) {
      case 0:
        return PostTopic.funnyMoment;
      case 1:
        return PostTopic.funnyMoment;
      case 2:
        return PostTopic.funnyMoment;
      case 3:
        return PostTopic.lostAndFound;
      case 4:
        return PostTopic.memorial;
      default:
        return PostTopic.funnyMoment;
    }
  }

  Future<void> _handlePost(BuildContext context) async {
    final content = _controller.text.trim();
    if (content.isEmpty) return;

    final topic = _getTopicFromChipIndex(_selectedChipIndex);
    final result = await _viewModel.createPost(
      content: content,
      topic: topic,
    );

    if (result is DataSuccess && mounted) {
      _viewModel.reset();
      Navigator.pop(context, result.data);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.read<ThemeProvider>().baseTheme;
    return ChangeNotifierProvider.value(
      value: _viewModel,
      child: Scaffold(
        backgroundColor: theme.surface,
        body: SafeArea(
          child: Column(
            children: [
              CustomAppBar(
                leftIcon: Icon(
                  Icons.close,
                  size: 26.d,
                  color: theme.subText,
                ),
                onLeftTap: () => Navigator.pop(context),
                rightAction: Consumer<CreatePostViewModel>(
                  builder: (context, viewModel, child) {
                    return CustomButton(
                      text: ViewConstants.postAction,
                      onPressed: viewModel.isCreating
                          ? null
                          : () => _handlePost(context),
                      width: null,
                      height: 32.h,
                      padding: EdgeInsets.symmetric(
                          horizontal: AppConstants.gap20Px.w),
                      borderRadius:
                          BorderRadius.circular(AppConstants.radiusMax),
                      textStyle: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: AppConstants.font14Px.f,
                      ),
                    );
                  },
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  child: Padding(
                    padding: EdgeInsets.all(AppConstants.gap20Px.w),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildAvatar(context, theme),
                        SizedBox(width: AppConstants.gap12Px.w),
                        Expanded(
                          child: Column(
                            children: [
                              _buildTextField(context, theme),
                              if (_selectedImages.isNotEmpty)
                                _buildImageGrid(context, theme),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              _buildBottomArea(context, theme),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAvatar(BuildContext context, BaseTheme theme) {
    return Container(
      width: 40.w,
      height: 40.h,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: theme.dividerColor),
      ),
      child: ClipOval(
        child: Image.network(
          "https://lh3.googleusercontent.com/aida-public/AB6AXuB-HFQ01rURx3tn-gVtgp5eAEgBLMLWGRpjOkRg4JMfYv9bAhESVA5XlH_zqYojuURuw18T7r0UYE2pU6TUK1lPtLnUlmLt2v3l3ioqZyZSSPhp9EmLNyI4mnTaRolIiz1Fbnv6m6b04ZxDG4Jyh47p8nrmOFL_8IpZUFmgZmHfQ7_2LIRIpxdHXQFIH6KMbfZthBGdUJJwwQdaZnFqfpcXl7EaRge0ZhNEVsQnWhaw4OWlXt3SUf6eifhiTnvKVsakQWIb4Tv-PzSe",
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) =>
              Icon(Icons.person, color: theme.subText),
        ),
      ),
    );
  }

  Widget _buildTextField(BuildContext context, BaseTheme theme) {
    return TextField(
      controller: _controller,
      autofocus: true,
      maxLines: null,
      style: TextStyle(
        fontSize: AppConstants.font18Px.f,
        color: theme.primaryText,
        height: 1.4,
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

  Widget _buildImageGrid(BuildContext context, BaseTheme theme) {
    return Container(
      margin: EdgeInsets.only(top: AppConstants.gap16Px.h),
      child: GridView.builder(
        shrinkWrap: true,
        physics: NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: AppConstants.gap8Px.w,
          mainAxisSpacing: AppConstants.gap8Px.h,
          childAspectRatio: 1.0,
        ),
        itemCount: _selectedImages.length,
        itemBuilder: (context, index) {
          return _buildImageItem(context, theme, index);
        },
      ),
    );
  }

  Widget _buildImageItem(BuildContext context, BaseTheme theme, int index) {
    final image = _selectedImages[index];
    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppConstants.radius12Px),
            border: Border.all(color: theme.dividerColor),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppConstants.radius12Px),
            child: Image.file(
              File(image.path),
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
            ),
          ),
        ),
        Positioned(
          top: 8.h,
          right: 8.w,
          child: GestureDetector(
            onTap: () => _removeImage(index),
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
    );
  }

  Widget _buildBottomArea(BuildContext context, BaseTheme theme) {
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
            color: theme.themeData.brightness == Brightness.dark
                ? theme.surface
                : Color(0xFFF9FAFB),
            border: Border(
              top: BorderSide(color: theme.dividerColor),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.verified_user_outlined,
                  color: theme.subText, size: 22.d),
              SizedBox(width: AppConstants.gap12Px.w),
              Expanded(
                child: TranslatedText(
                  ViewConstants.postReviewWarning,
                  style: TextStyle(
                    fontSize: AppConstants.font14Px.f,
                    fontWeight: FontWeight.w500,
                    color: theme.subText,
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
            color: theme.surface,
          ),
          child: Row(
            children: [
              IconButton(
                onPressed: _selectedImages.length >= 4 ? null : _openCamera,
                icon: Icon(Icons.photo_camera,
                    size: 28.d,
                    color: _selectedImages.length >= 4
                        ? theme.subText
                        : theme.primary),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  hoverColor: theme.primary.withAlpha(13),
                ),
              ),
              IconButton(
                onPressed: _selectedImages.length >= 4 ? null : _openGallery,
                icon: Icon(Icons.image,
                    size: 28.d,
                    color: _selectedImages.length >= 4
                        ? theme.subText
                        : theme.primary),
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

  void _openCamera() async {
    await AppRouter.pushNamed(
      context,
      AppRoutes.camera.path,
      arguments: {
        'onImageCaptured': (XFile image) async {
          await _handleImageSelected(image);
        },
      },
    );
  }

  void _openGallery() async {
    await pickImageFromGallery(
      onImagePicked: (XFile image) async {
        await _handleImageSelected(image);
      },
    );
  }

  Future<void> _handleImageSelected(XFile image) async {
    if (_selectedImages.length >= 4) return;

    setState(() {
      _selectedImages.add(image);
    });
  }

  void _removeImage(int index) {
    setState(() {
      _selectedImages.removeAt(index);
    });
  }
}
