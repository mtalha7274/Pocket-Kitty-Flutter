import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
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

import '../../config/router/app_router.dart';
import '../../views/camera.dart';
import '../../config/theme/base.dart';
import '../../core/resources/data_state.dart';
import '../../injection_container.dart';
import '../../models/post_models.dart';
import '../../viewmodels/auth_view_model.dart';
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
      AppRouter.pop(context, result.data);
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
                onLeftTap: () => AppRouter.pop(context),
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
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              return Column(
                                children: [
                                  _buildTextField(context, theme),
                                  if (_selectedImages.isNotEmpty)
                                    _buildImageGrid(
                                        context, theme, constraints.maxWidth),
                                ],
                              );
                            },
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
    final authViewModel = context.read<AuthViewModel>();
    final appUser = authViewModel.appUser;
    final photoUrl = appUser?.photoUrl;
    final userName = appUser?.name ?? ViewConstants.unknown.tr();

    final initials = userName
        .split(' ')
        .map((n) => n.isNotEmpty ? n[0].toUpperCase() : '')
        .take(2)
        .join();

    return Container(
      width: 40.w,
      height: 40.h,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: theme.dividerColor),
      ),
      child: ClipOval(
        child: photoUrl != null
            ? CachedNetworkImage(
                imageUrl: photoUrl,
                width: 40.w,
                height: 40.h,
                fit: BoxFit.cover,
                placeholder: (context, url) => Container(
                  width: 40.w,
                  height: 40.h,
                  color: theme.dividerColor,
                  child: Center(
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: theme.primary,
                    ),
                  ),
                ),
                errorWidget: (context, url, error) => Container(
                  width: 40.w,
                  height: 40.h,
                  decoration: BoxDecoration(
                    color: theme.dividerColor,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      initials,
                      style: TextStyle(
                        color: theme.primaryText,
                        fontWeight: FontWeight.bold,
                        fontSize: AppConstants.font14Px.f,
                      ),
                    ),
                  ),
                ),
              )
            : Container(
                width: 40.w,
                height: 40.h,
                decoration: BoxDecoration(
                  color: theme.dividerColor,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    initials,
                    style: TextStyle(
                      color: theme.primaryText,
                      fontWeight: FontWeight.bold,
                      fontSize: AppConstants.font14Px.f,
                    ),
                  ),
                ),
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
        fontSize: AppConstants.font16Px.f,
        color: theme.primaryText,
        height: 1.4,
      ),
      decoration: InputDecoration(
        hintText: ViewConstants.shareYourStoryHint.tr(),
        hintStyle: TextStyle(
          fontSize: AppConstants.font16Px.f,
          color: theme.inputHint,
        ),
        border: InputBorder.none,
        focusedBorder: InputBorder.none,
        enabledBorder: InputBorder.none,
        errorBorder: InputBorder.none,
        disabledBorder: InputBorder.none,
        contentPadding: EdgeInsets.zero,
      ),
    );
  }

  Widget _buildImageGrid(
      BuildContext context, BaseTheme theme, double availableWidth) {
    return Container(
      margin: EdgeInsets.only(top: AppConstants.gap16Px.h),
      child: _buildImageLayout(context, theme, availableWidth),
    );
  }

  Widget _buildImageLayout(
      BuildContext context, BaseTheme theme, double availableWidth) {
    final imageSize = availableWidth;
    final halfSize = (availableWidth - 1.d) / 2;

    if (_selectedImages.length == 1) {
      return Container(
        width: imageSize,
        height: imageSize,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppConstants.radius10Px),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppConstants.radius10Px),
          child: _buildImageItem(context, theme, 0, imageSize, imageSize),
        ),
      );
    }

    if (_selectedImages.length == 2) {
      return Container(
        width: imageSize,
        height: imageSize,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppConstants.radius10Px),
        ),
        child: Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(AppConstants.radius10Px),
                  bottomLeft: Radius.circular(AppConstants.radius10Px),
                ),
                child: _buildImageItem(context, theme, 0, halfSize, imageSize),
              ),
            ),
            Container(width: 1.d, color: theme.surface),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.only(
                  topRight: Radius.circular(AppConstants.radius10Px),
                  bottomRight: Radius.circular(AppConstants.radius10Px),
                ),
                child: _buildImageItem(context, theme, 1, halfSize, imageSize),
              ),
            ),
          ],
        ),
      );
    }

    if (_selectedImages.length == 3) {
      return Container(
        width: imageSize,
        height: imageSize,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppConstants.radius10Px),
        ),
        child: Column(
          children: [
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(AppConstants.radius10Px),
                      ),
                      child: _buildImageItem(
                          context, theme, 0, halfSize, halfSize),
                    ),
                  ),
                  Container(width: 1.d, color: theme.surface),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.only(
                        topRight: Radius.circular(AppConstants.radius10Px),
                      ),
                      child: _buildImageItem(
                          context, theme, 1, halfSize, halfSize),
                    ),
                  ),
                ],
              ),
            ),
            Container(height: 1.d, color: theme.surface),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(AppConstants.radius10Px),
                  bottomRight: Radius.circular(AppConstants.radius10Px),
                ),
                child: _buildImageItem(context, theme, 2, imageSize, halfSize),
              ),
            ),
          ],
        ),
      );
    }

    if (_selectedImages.length == 4) {
      return Container(
        width: imageSize,
        height: imageSize,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppConstants.radius10Px),
        ),
        child: Column(
          children: [
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(AppConstants.radius10Px),
                      ),
                      child: _buildImageItem(
                          context, theme, 0, halfSize, halfSize),
                    ),
                  ),
                  Container(width: 1.d, color: theme.surface),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.only(
                        topRight: Radius.circular(AppConstants.radius10Px),
                      ),
                      child: _buildImageItem(
                          context, theme, 1, halfSize, halfSize),
                    ),
                  ),
                ],
              ),
            ),
            Container(height: 1.d, color: theme.surface),
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.only(
                        bottomLeft: Radius.circular(AppConstants.radius10Px),
                      ),
                      child: _buildImageItem(
                          context, theme, 2, halfSize, halfSize),
                    ),
                  ),
                  Container(width: 1.d, color: theme.surface),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.only(
                        bottomRight: Radius.circular(AppConstants.radius10Px),
                      ),
                      child: _buildImageItem(
                          context, theme, 3, halfSize, halfSize),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildImageItem(BuildContext context, BaseTheme theme, int index,
      double width, double height) {
    final image = _selectedImages[index];
    return Stack(
      children: [
        Image.file(
          File(image.path),
          fit: BoxFit.cover,
          width: width,
          height: height,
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
            color: theme.background,
            border: Border(
              top: BorderSide(color: theme.dividerColor),
              bottom: BorderSide(color: theme.dividerColor),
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
                        ? theme.primary.withAlpha(100)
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
                        ? theme.primary.withAlpha(100)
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
    await AppRouter.push(
      context,
      CameraView(
        onImageCaptured: (XFile image) async {
          await _handleImageSelected(image);
        },
      ),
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
