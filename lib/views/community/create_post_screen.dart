import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:v_video_compressor/v_video_compressor.dart';
import 'package:pet_assistant/core/constants/view_constants.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import 'package:pet_assistant/core/extensions/int.dart';
import 'package:pet_assistant/widgets/translated_text.dart';
import 'package:pet_assistant/models/post_topic_model.dart';
import 'package:pet_assistant/views/community/select_topic_screen.dart';
import 'package:pet_assistant/widgets/custom_app_bar.dart';
import 'package:pet_assistant/widgets/custom_button.dart';
import 'package:provider/provider.dart';

import '../../config/router/app_router.dart';
import '../../core/resources/custom_exceptions.dart';
import '../../core/utils/ui_utils.dart';
import '../../models/auth_models.dart';
import '../../viewmodels/community_feed_view_model.dart';
import '../../config/theme/base.dart';
import '../../config/theme/fonts.dart';
import '../../models/post_models.dart';
import '../../injection_container.dart';
import '../../viewmodels/auth_view_model.dart';
import '../../viewmodels/create_post_view_model.dart';
import '../../viewmodels/providers/theme_provider.dart';
import '../mixins/image_editor.dart';
import '../mixins/image_picker.dart';
import 'location_search_screen.dart';

class CreatePostScreen extends StatefulWidget {
  const CreatePostScreen({super.key});

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen>
    with ImagePickerMixin, ImageEditorMixin {
  late final CreatePostViewModel _viewModel;
  final TextEditingController _controller = TextEditingController();
  final TextEditingController _titleController = TextEditingController();
  final FocusNode _contentFocusNode = FocusNode();
  final List<_ComposerMediaDraft> _selectedMedia = [];
  bool _showHeadingField = false;

  @override
  void initState() {
    super.initState();
    _viewModel = sl<CreatePostViewModel>();
    unawaited(_viewModel.ensureTopicsLoaded());
    _controller.addListener(() {
      setState(() {});
    });
    _titleController.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _titleController.dispose();
    _contentFocusNode.dispose();
    super.dispose();
  }

  String? _composePostTitle() {
    if (!_showHeadingField) return null;
    final heading = _titleController.text.trim();
    if (heading.isEmpty) return null;
    return heading;
  }

  Future<void> _handlePost(BuildContext context) async {
    final title = _composePostTitle();
    final content = _controller.text.trim();
    final hasMedia = _selectedMedia.isNotEmpty;

    if (content.isEmpty && !hasMedia && title == null) return;

    final authViewModel = context.read<AuthViewModel>();
    var appUser = authViewModel.appUser;
    if (appUser == null || appUser.id == null) return;

    if (appUser.location == null) {
      final communityFeedViewModel = context.read<CommunityFeedViewModel>();
      final location = await AppRouter.push<AppUserLocation>(
        context,
        LocationSearchScreen(
          communityFeedViewModel: communityFeedViewModel,
        ),
        transition: RouteTransition.bottomUp,
      );
      if (location == null || !context.mounted) return;
      final updatedUser = authViewModel.appUser;
      if (updatedUser == null ||
          updatedUser.id == null ||
          updatedUser.location == null) {
        return;
      }
      appUser = updatedUser;
    }

    final topic = _viewModel.selectedTopic;
    final localMediaItems = <PostMedia>[];
    final mediaUploads = <PostMediaUpload>[];

    for (final draft in _selectedMedia) {
      final file = File(draft.uploadPath);
      int? width = draft.width;
      int? height = draft.height;

      if (await file.exists()) {
        if (draft.isImage) {
          final bytes = await file.readAsBytes();
          final codec = await ui.instantiateImageCodec(bytes);
          final frame = await codec.getNextFrame();
          width = frame.image.width;
          height = frame.image.height;
          frame.image.dispose();
        }

        final upload = PostMediaUpload(
          originalPath: draft.originalPath,
          localFilePath: draft.uploadPath,
          width: width,
          height: height,
          type: draft.type,
          thumbnailLocalPath: draft.thumbnailPath,
          thumbnailHeight: draft.thumbnailHeight,
          thumbnailWidth: draft.thumbnailWidth,
        );
        mediaUploads.add(upload);
        localMediaItems.add(upload.toLocalPostMedia());
      }
    }

    final optimisticPost = Post(
      authorId: appUser.id!,
      authorName: appUser.name,
      authorPhotoUrl: appUser.photoUrl,
      title: title,
      content: content,
      topicId: topic?.id,
      topicName: topic?.name,
      topicSlug: topic?.slug,
      topicIsOfficial: topic?.isOfficial,
      mediaUrls: localMediaItems.isNotEmpty ? localMediaItems : null,
      updatedAt: DateTime.now(),
      createdAt: DateTime.now(),
      isUploading: true,
      locationId: appUser.location?.id,
    );

    final uploadData = {
      'optimisticPost': optimisticPost,
      'title': title,
      'content': content,
      'topic': topic,
      'mediaUploads': mediaUploads,
      'locationId': appUser.location?.id,
    };

    if (!context.mounted) return;
    _viewModel.reset();
    AppRouter.pop(context, uploadData);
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
                    final isCompressing =
                        _selectedMedia.any((media) => media.isProcessing);
                    final title = _composePostTitle();
                    final content = _controller.text.trim();
                    final hasMedia = _selectedMedia.isNotEmpty;
                    final canPost =
                        content.isNotEmpty || hasMedia || title != null;
                    return CustomButton(
                      text: ViewConstants.postAction,
                      onPressed:
                          (viewModel.isCreating || isCompressing || !canPost)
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
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => FocusScope.of(context)
                            .requestFocus(_contentFocusNode),
                        child: ConstrainedBox(
                          constraints:
                              BoxConstraints(minHeight: constraints.maxHeight),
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
                                          if (_selectedMedia.isNotEmpty)
                                            _buildImageGrid(context, theme,
                                                constraints.maxWidth),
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
                    );
                  },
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
      width: 40.d,
      height: 40.d,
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
    return Column(
      children: [
        Gap(AppConstants.gap8Px.h),
        if (_showHeadingField) ...[
          TextField(
            controller: _titleController,
            textCapitalization: TextCapitalization.sentences,
            autocorrect: false,
            maxLines: null,
            minLines: 1,
            style: AppFonts.text.copyWith(
              fontSize: AppConstants.font18Px.f,
              fontWeight: FontWeight.w700,
            ),
            decoration: InputDecoration(
              isDense: true,
              hintText: ViewConstants.postHeadingHint.tr(),
              hintStyle: TextStyle(
                fontSize: AppConstants.font18Px.f,
                color: theme.inputHint,
                fontWeight: FontWeight.w700,
              ),
              border: InputBorder.none,
              focusedBorder: InputBorder.none,
              enabledBorder: InputBorder.none,
              errorBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              contentPadding: EdgeInsets.zero,
            ),
          ),
          Gap(AppConstants.gap12Px.h),
        ],
        TextField(
          controller: _controller,
          focusNode: _contentFocusNode,
          autofocus: true,
          autocorrect: false,
          maxLines: null,
          minLines: 1,
          style: AppFonts.text,
          decoration: InputDecoration(
            isDense: true,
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
        ),
      ],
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

    if (_selectedMedia.length == 1) {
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

    if (_selectedMedia.length == 2) {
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

    if (_selectedMedia.length == 3) {
      return Container(
        width: imageSize,
        height: imageSize,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppConstants.radius10Px),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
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
                  Container(height: 1.d, color: theme.surface),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.only(
                        bottomLeft: Radius.circular(AppConstants.radius10Px),
                      ),
                      child: _buildImageItem(
                          context, theme, 1, halfSize, halfSize),
                    ),
                  ),
                ],
              ),
            ),
            Container(width: 1.d, color: theme.surface),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.only(
                  topRight: Radius.circular(AppConstants.radius10Px),
                  bottomRight: Radius.circular(AppConstants.radius10Px),
                ),
                child: _buildImageItem(context, theme, 2, halfSize, imageSize),
              ),
            ),
          ],
        ),
      );
    }

    if (_selectedMedia.length == 4) {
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
    final media = _selectedMedia[index];
    final previewPath = media.previewPath;

    return Stack(
      children: [
        if (previewPath != null)
          Image.file(
            File(previewPath),
            fit: BoxFit.cover,
            width: width,
            height: height,
            errorBuilder: (context, error, stackTrace) => Container(
              width: width,
              height: height,
              color: Colors.black,
            ),
          )
        else
          Container(
            width: width,
            height: height,
            color: Colors.black,
          ),
        if (media.isVideo)
          Positioned.fill(
            child: Center(
              child: Icon(
                Icons.play_circle_outline,
                size: 44.d,
                color: Colors.white,
              ),
            ),
          ),
        if (media.isProcessing)
          Container(
            width: width,
            height: height,
            color: Colors.black.withAlpha(128),
            child: Center(
              child: SizedBox(
                width: 60.d,
                height: 60.d,
                child: CircularProgressIndicator(
                  value: media.progress,
                  strokeWidth: 1,
                  color: theme.white,
                  backgroundColor: theme.white.withAlpha(51),
                ),
              ),
            ),
          ),
        Positioned(
          top: 8.h,
          right: 8.w,
          child: GestureDetector(
            onTap: () => _removeMedia(index),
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
    final isMediaLimitReached =
        _selectedMedia.length >= AppConstants.maxPostMediaCount;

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
        Consumer<CreatePostViewModel>(
          builder: (context, viewModel, child) {
            if (viewModel.isTopicsLoading && viewModel.topics.isEmpty) {
              return SizedBox(
                height: 54.h,
                child: Center(
                  child: SizedBox(
                    width: 20.d,
                    height: 20.d,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: theme.primary,
                    ),
                  ),
                ),
              );
            }

            final selected = viewModel.selectedTopic;
            final displayName = selected?.name ?? '';

            return Padding(
              padding: EdgeInsets.symmetric(horizontal: AppConstants.gap16Px.w),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius:
                      BorderRadius.circular(AppConstants.radius16Px),
                  onTap: () async {
                    final topic = await AppRouter.push<PostTopicModel>(
                      context,
                      const SelectTopicScreen(),
                    );
                    if (topic != null && context.mounted) {
                      viewModel.mergeTopicFromSelection(topic);
                    }
                  },
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: AppConstants.gap16Px.w,
                      vertical: AppConstants.gap12Px.h,
                    ),
                    decoration: BoxDecoration(
                      color: theme.inputBackground,
                      borderRadius:
                          BorderRadius.circular(AppConstants.radius16Px),
                      border: Border.all(color: theme.dividerColor),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.tag_outlined,
                          color: theme.subText,
                          size: 22.d,
                        ),
                        SizedBox(width: AppConstants.gap12Px.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              TranslatedText(
                                ViewConstants.communityTopicLabel,
                                style: TextStyle(
                                  color: theme.subText,
                                  fontSize: AppConstants.font12Px.f,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Gap(AppConstants.gap4Px.h),
                              Text(
                                displayName.isEmpty
                                    ? ViewConstants.tapToChooseOrCreateTopic
                                        .tr()
                                    : displayName,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: displayName.isEmpty
                                      ? theme.inputHint
                                      : theme.primaryText,
                                  fontSize: AppConstants.font14Px.f,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right,
                          color: theme.subText,
                          size: 22.d,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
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
                onPressed: isMediaLimitReached ? null : _openGallery,
                icon: Icon(Icons.image,
                    size: 28.d,
                    color: isMediaLimitReached
                        ? theme.primary.withAlpha(100)
                        : theme.primary),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.transparent,
                ),
              ),
              IconButton(
                onPressed: isMediaLimitReached ? null : _openVideoGallery,
                icon: Icon(
                  Icons.videocam_outlined,
                  size: 28.d,
                  color: isMediaLimitReached
                      ? theme.primary.withAlpha(100)
                      : theme.primary,
                ),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.transparent,
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: () {
                  setState(() {
                    _showHeadingField = !_showHeadingField;
                  });
                },
                icon: Icon(
                  Icons.text_fields,
                  size: 28.d,
                  color: _showHeadingField ? theme.primary : theme.subText,
                ),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.transparent,
                ),
                tooltip: ViewConstants.addHeading.tr(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _openGallery() async {
    await pickImageFromGallery(
      onImagePicked: (XFile image) async {
        await _handleImageSelected(image);
      },
    );
  }

  void _openVideoGallery() async {
    await pickVideoFromGallery(
      onVideoPicked: (XFile video) async {
        await _handleVideoSelected(video);
      },
    );
  }

  Future<void> _handleImageSelected(XFile image) async {
    if (_selectedMedia.length >= AppConstants.maxPostMediaCount) return;

    final draft = _ComposerMediaDraft(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      originalPath: image.path,
      previewPath: image.path,
      uploadPath: image.path,
      type: AppConstants.mediaTypeImage,
      isProcessing: true,
      progress: 0.0,
    );

    if (mounted) {
      setState(() {
        _selectedMedia.add(draft);
      });
    }

    final stopwatch = Stopwatch()..start();
    StreamSubscription<double>? progressSubscription;
    bool compressionCompleted = false;

    progressSubscription = Stream.periodic(
      const Duration(milliseconds: 50),
      (i) {
        final elapsed = stopwatch.elapsedMilliseconds;
        final targetDuration = 2000;
        if (elapsed < targetDuration) {
          return elapsed / targetDuration;
        }
        return 1.0;
      },
    ).listen((progress) {
      if (mounted && !compressionCompleted) {
        _updateMediaProgress(draft.id, progress);
      }
    });

    try {
      final originalFile = File(image.path);
      final compressedFile = await compressImage(originalFile);
      compressionCompleted = true;

      await progressSubscription.cancel();
      stopwatch.stop();

      final elapsed = stopwatch.elapsedMilliseconds;
      final remainingTime = 2000 - elapsed;

      if (mounted) {
        _updateMediaProgress(draft.id, 1.0);
      }

      if (remainingTime > 0) {
        await Future.delayed(Duration(milliseconds: remainingTime + 200));
      } else {
        await Future.delayed(const Duration(milliseconds: 200));
      }

      if (mounted) {
        _updateMediaDraft(
          draft.id,
          (current) => current.copyWith(
            uploadPath: compressedFile.path,
            isProcessing: false,
            progress: 0.0,
          ),
        );
      }
    } catch (_) {
      compressionCompleted = true;
      await progressSubscription.cancel();
      stopwatch.stop();

      if (mounted) {
        _updateMediaDraft(
          draft.id,
          (current) => current.copyWith(
            isProcessing: false,
            progress: 0.0,
          ),
        );
      }
    }
  }

  Future<void> _handleVideoSelected(XFile video) async {
    if (_selectedMedia.length >= AppConstants.maxPostMediaCount) return;

    try {
      final durationMs = await getVideoDurationMs(video.path);
      if ((durationMs ?? 0) > AppConstants.maxVideoDurationMs) {
        showToast(ViewConstants.videoTooLong);
        return;
      }
    } catch (_) {
      showToast(ViewConstants.somethingWentWrong);
      return;
    }

    final draft = _ComposerMediaDraft(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      originalPath: video.path,
      uploadPath: video.path,
      type: AppConstants.mediaTypeVideo,
      isProcessing: true,
      progress: 0.0,
    );

    if (mounted) {
      setState(() {
        _selectedMedia.add(draft);
      });
    }

    final compressionSubscription = VVideoCompressor.listen(
      (event) {
        if (!mounted || event.videoPath != video.path) return;
        final normalizedProgress = event.progress.clamp(0.02, 0.98);
        _updateMediaProgress(draft.id, normalizedProgress);
      },
    );

    _updateMediaProgress(draft.id, 0.02);

    try {
      final preparedVideo = await prepareVideoForPost(
        videoPath: video.path,
      );

      await compressionSubscription.cancel();

      if (!mounted) return;

      _updateMediaProgress(draft.id, 1.0);

      _updateMediaDraft(
        draft.id,
        (current) => current.copyWith(
          previewPath: preparedVideo.thumbnailLocalPath ?? current.previewPath,
          uploadPath: preparedVideo.localFilePath,
          thumbnailPath: preparedVideo.thumbnailLocalPath,
          thumbnailHeight: preparedVideo.thumbnailHeight,
          thumbnailWidth: preparedVideo.thumbnailWidth,
          width: preparedVideo.width,
          height: preparedVideo.height,
          isProcessing: false,
          progress: 0.0,
        ),
      );
    } catch (error) {
      await compressionSubscription.cancel();

      if (!mounted) return;

      _removeMediaById(draft.id);
      showToast(
        error is CustomException
            ? error.message
            : ViewConstants.somethingWentWrong,
      );
    }
  }

  void _updateMediaDraft(
    String id,
    _ComposerMediaDraft Function(_ComposerMediaDraft current) update,
  ) {
    final index = _selectedMedia.indexWhere((media) => media.id == id);
    if (index == -1 || !mounted) return;

    setState(() {
      _selectedMedia[index] = update(_selectedMedia[index]);
    });
  }

  void _updateMediaProgress(String id, double progress) {
    _updateMediaDraft(
      id,
      (current) => current.copyWith(progress: progress),
    );
  }

  void _removeMedia(int index) {
    if (!mounted) return;
    setState(() {
      _selectedMedia.removeAt(index);
    });
  }

  void _removeMediaById(String id) {
    final index = _selectedMedia.indexWhere((media) => media.id == id);
    if (index == -1 || !mounted) return;

    setState(() {
      _selectedMedia.removeAt(index);
    });
  }
}

class _ComposerMediaDraft {
  final String id;
  final String originalPath;
  final String? previewPath;
  final String uploadPath;
  final String type;
  final String? thumbnailPath;
  final int? thumbnailHeight;
  final int? thumbnailWidth;
  final int? width;
  final int? height;
  final bool isProcessing;
  final double progress;

  const _ComposerMediaDraft({
    required this.id,
    required this.originalPath,
    this.previewPath,
    required this.uploadPath,
    required this.type,
    this.thumbnailPath,
    this.thumbnailHeight,
    this.thumbnailWidth,
    this.width,
    this.height,
    this.isProcessing = false,
    this.progress = 0.0,
  });

  bool get isImage => type == AppConstants.mediaTypeImage;
  bool get isVideo => type == AppConstants.mediaTypeVideo;

  _ComposerMediaDraft copyWith({
    String? previewPath,
    String? uploadPath,
    String? thumbnailPath,
    int? thumbnailHeight,
    int? thumbnailWidth,
    int? width,
    int? height,
    bool? isProcessing,
    double? progress,
  }) {
    return _ComposerMediaDraft(
      id: id,
      originalPath: originalPath,
      previewPath: previewPath ?? this.previewPath,
      uploadPath: uploadPath ?? this.uploadPath,
      type: type,
      thumbnailPath: thumbnailPath ?? this.thumbnailPath,
      thumbnailHeight: thumbnailHeight ?? this.thumbnailHeight,
      thumbnailWidth: thumbnailWidth ?? this.thumbnailWidth,
      width: width ?? this.width,
      height: height ?? this.height,
      isProcessing: isProcessing ?? this.isProcessing,
      progress: progress ?? this.progress,
    );
  }
}
