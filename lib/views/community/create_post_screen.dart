import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gap/gap.dart';
import 'package:image_picker/image_picker.dart';
import 'package:keyboard_actions/keyboard_actions.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/core/constants/view_constants.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import 'package:pet_assistant/core/extensions/int.dart';
import 'package:pet_assistant/core/utils/helpers.dart';
import 'package:pet_assistant/models/select_topic_result.dart';
import 'package:pet_assistant/widgets/translated_text.dart';
import 'package:pet_assistant/views/community/select_topic_screen.dart';
import 'package:pet_assistant/widgets/community_feed_widgets/community_feed_filter_tile.dart';
import 'package:pet_assistant/widgets/custom_app_bar.dart';
import 'package:pet_assistant/widgets/custom_button.dart';
import 'package:pet_assistant/widgets/profile_avatar.dart';
import 'package:provider/provider.dart';

import '../../config/router/app_router.dart';
import '../../core/resources/custom_exceptions.dart';
import '../../core/utils/community_storage_paths.dart';
import '../../core/utils/ui_utils.dart';
import '../../config/theme/base.dart';
import '../../config/theme/fonts.dart';
import '../../data/repositories/remote/storage/storage_repository.dart';
import '../../models/post_models.dart';
import '../../models/storage_upload_models.dart';
import '../../injection_container.dart';
import '../../viewmodels/auth_view_model.dart';
import '../../viewmodels/community_feed_view_model.dart';
import '../../viewmodels/create_post_view_model.dart';
import '../../viewmodels/providers/theme_provider.dart';
import '../sheets/location_type_selection_sheet.dart';
import '../mixins/image_editor.dart';
import '../mixins/image_picker.dart';

class CreatePostScreen extends StatefulWidget {
  const CreatePostScreen({super.key});

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen>
    with ImagePickerMixin, ImageEditorMixin {
  static const double _keyboardActionBarSize = 44.0;

  late final CreatePostViewModel _viewModel;
  late final StorageRepository _storageRepository;
  final TextEditingController _controller = TextEditingController();
  final TextEditingController _titleController = TextEditingController();
  final FocusNode _titleFocusNode = FocusNode();
  final FocusNode _contentFocusNode = FocusNode();
  final List<_ComposerMediaDraft> _selectedMedia = [];
  final List<PreparedStorageUploadSlot> _unusedPreparedMediaSlots = [];
  final List<PreparedStorageUploadSlot> _unusedPreparedThumbnailSlots = [];
  bool _showHeadingField = false;
  bool _topicValidationError = false;

  @override
  void initState() {
    super.initState();
    _viewModel = sl<CreatePostViewModel>();
    _storageRepository = sl<StorageRepository>();
    unawaited(_bootstrapCreatePostTopics());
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
    _titleFocusNode.dispose();
    _contentFocusNode.dispose();
    super.dispose();
  }

  Future<void> _bootstrapCreatePostTopics() async {
    await _viewModel.ensureTopicsLoaded();
    if (!mounted) return;
    _viewModel.applyDefaultTopicFromRecentIfNeeded();
  }

  String _composerTopicLabel(CreatePostViewModel viewModel) {
    final selected = viewModel.selectedTopic;
    if (selected != null) {
      return selected.name;
    }
    return ViewConstants.selectTopicChipPlaceholder.tr();
  }

  String? _composePostTitle() {
    if (!_showHeadingField) return null;
    final heading = _titleController.text.trim();
    if (heading.isEmpty) return null;
    return heading;
  }

  Future<void> _handleLocationTap(BuildContext context) async {
    final feedViewModel = context.read<CommunityFeedViewModel>();
    showModalSheet(
      context: context,
      content: LocationTypeSelectionSheet(
        communityFeedViewModel: feedViewModel,
      ),
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
    );
  }

  Future<void> _handlePost(BuildContext context) async {
    final title = _composePostTitle();
    final content = _controller.text.trim();
    final hasMedia = _selectedMedia.isNotEmpty;

    if (content.isEmpty && !hasMedia && title == null) return;

    if (_viewModel.selectedTopic == null) {
      setState(() {
        _topicValidationError = true;
      });
      return;
    }

    final authViewModel = context.read<AuthViewModel>();
    final appUser = authViewModel.appUser;
    if (appUser == null || appUser.id == null) return;
    final feedViewModel = context.read<CommunityFeedViewModel>();

    final topic = _viewModel.selectedTopic;
    final localMediaItems = <PostMedia>[];
    final mediaUploads = <PostMediaUpload>[];
    final locationId = feedViewModel.createPostLocationId;
    final selectedLocation =
        locationId == null ? null : feedViewModel.selectedCommunityLocation;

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
          storageFilePath: draft.preparedUploadSlot?.filePath,
          thumbnailStorageFilePath: draft.preparedThumbnailUploadSlot?.filePath,
          preparedUploadSlot: draft.preparedUploadSlot ??
              _preparePostMediaUploadSlot(
                slotKey: draft.id,
                contentType: _expectedUploadContentTypeForMediaDraft(draft),
              ),
          preparedThumbnailUploadSlot: draft.preparedThumbnailUploadSlot ??
              (draft.isVideo
                  ? _preparePostThumbnailUploadSlot(
                      slotKey: '${draft.id}_thumbnail',
                      contentType: 'image/jpeg',
                    )
                  : null),
        );
        mediaUploads.add(upload);
        localMediaItems.add(upload.toLocalPostMedia());
      }
    }

    final optimisticPost = Post(
      authorId: appUser.id!,
      authorName: appUser.name,
      authorPhotoUrl: appUser.photoUrl,
      authorTier: appUser.tier,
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
      locationId: locationId,
      countryId: selectedLocation?.countryId,
      locationCity: selectedLocation?.city,
      locationCountry: selectedLocation?.country,
      locationCountryCode: selectedLocation?.countryCode,
    );

    final uploadData = {
      'optimisticPost': optimisticPost,
      'title': title,
      'content': content,
      'topic': topic,
      'mediaUploads': mediaUploads,
      'locationId': locationId,
    };

    if (!context.mounted) return;
    _viewModel.reset();
    AppRouter.pop(context, uploadData);
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.read<ThemeProvider>().baseTheme;
    final isComposerFocused =
        _titleFocusNode.hasFocus || _contentFocusNode.hasFocus;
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
                child: KeyboardActions(
                  config: keyboardActionbuildConfig(
                    context,
                    [_titleFocusNode, _contentFocusNode],
                    showArrows: false,
                  ),
                  barSize: _keyboardActionBarSize,
                  autoScroll: false,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return SingleChildScrollView(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: _requestContentFocus,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                                minHeight: constraints.maxHeight),
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: AppConstants.gap20Px.w,
                                vertical: AppConstants.gap16Px.h,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Consumer2<CreatePostViewModel,
                                          CommunityFeedViewModel>(
                                        builder: (context, viewModel,
                                            feedViewModel, child) {
                                          return CommunityFeedFilterTile(
                                            theme: theme,
                                            isTopicsLoading:
                                                viewModel.isTopicsLoading &&
                                                    viewModel.topics.isEmpty,
                                            topicLabel: _composerTopicLabel(
                                              viewModel,
                                            ),
                                            topicMuted:
                                                viewModel.selectedTopic == null,
                                            topicChipHasError:
                                                _topicValidationError,
                                            showLocationChip: true,
                                            locationLabel: feedViewModel
                                                    .locationLabel ??
                                                ViewConstants.worldwide.tr(),
                                            padding: EdgeInsets.zero,
                                            showBottomBorder: false,
                                            onTopicTap: () async {
                                              final result = await AppRouter
                                                  .push<SelectTopicResult?>(
                                                context,
                                                const SelectTopicScreen(),
                                              );
                                              if (result
                                                      is SelectTopicResultTopic &&
                                                  context.mounted) {
                                                viewModel
                                                    .mergeTopicFromSelection(
                                                  result.topic,
                                                );
                                                setState(() {
                                                  _topicValidationError = false;
                                                });
                                              }
                                            },
                                            onLocationTap: () =>
                                                _handleLocationTap(context),
                                          );
                                        },
                                      ),
                                      if (_topicValidationError) ...[
                                        Gap(AppConstants.gap4Px.h),
                                        TranslatedText(
                                          ViewConstants
                                              .selectTopicToPostValidation,
                                          style: TextStyle(
                                            color: theme.critical,
                                            fontSize: AppConstants.font12Px.f,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  Gap(AppConstants.gap16Px.h),
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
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
                                                  _buildImageGrid(
                                                    context,
                                                    theme,
                                                    constraints.maxWidth,
                                                  ),
                                              ],
                                            );
                                          },
                                        ),
                                      ),
                                    ],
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
              ),
              _buildBottomArea(
                context,
                theme,
                hasKeyboardActionBar: isComposerFocused,
              ),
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

    return Container(
      width: 40.d,
      height: 40.d,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: theme.dividerColor),
      ),
      child: ClipOval(
        child: ProfileAvatar(
          url: photoUrl,
          size: 40.d,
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
            focusNode: _titleFocusNode,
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
          textCapitalization: TextCapitalization.sentences,
          focusNode: _contentFocusNode,
          autofocus: true,
          autocorrect: false,
          onTap: _requestContentFocus,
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
    final mediaDividerThickness = 2.d;
    final halfSize = (availableWidth - mediaDividerThickness) / 2;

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
      final twoMediaHeight = imageSize / 2;
      return Container(
        width: imageSize,
        height: twoMediaHeight,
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
                child: _buildImageItem(
                    context, theme, 0, halfSize, twoMediaHeight),
              ),
            ),
            Container(width: mediaDividerThickness, color: theme.surface),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.only(
                  topRight: Radius.circular(AppConstants.radius10Px),
                  bottomRight: Radius.circular(AppConstants.radius10Px),
                ),
                child: _buildImageItem(
                    context, theme, 1, halfSize, twoMediaHeight),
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
                  Container(
                      height: mediaDividerThickness, color: theme.surface),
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
            Container(width: mediaDividerThickness, color: theme.surface),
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
                  Container(width: mediaDividerThickness, color: theme.surface),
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
            Container(height: mediaDividerThickness, color: theme.surface),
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
                  Container(width: mediaDividerThickness, color: theme.surface),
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

  Widget _buildBottomArea(
    BuildContext context,
    BaseTheme theme, {
    required bool hasKeyboardActionBar,
  }) {
    final isMediaLimitReached =
        _selectedMedia.length >= AppConstants.maxPostMediaCount;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          width: double.infinity,
          padding: EdgeInsets.only(
            left: AppConstants.gap12Px.w,
            right: AppConstants.gap12Px.w,
            bottom: hasKeyboardActionBar ? _keyboardActionBarSize : 0,
          ),
          decoration: BoxDecoration(
            color: theme.surface,
            border: Border(
              top: BorderSide(color: theme.dividerColor),
            ),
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
    _dismissComposerFocus();
    await pickImageFromGallery(
      onImagePicked: (XFile image) async {
        await _handleImageSelected(image);
      },
    );
  }

  void _openVideoGallery() async {
    _dismissComposerFocus();
    await pickVideoFromGallery(
      onVideoPicked: (XFile video) async {
        await _handleVideoSelected(video);
      },
    );
  }

  Future<void> _handleImageSelected(XFile image) async {
    if (_selectedMedia.length >= AppConstants.maxPostMediaCount) return;
    final draftId = DateTime.now().microsecondsSinceEpoch.toString();

    final draft = _ComposerMediaDraft(
      id: draftId,
      originalPath: image.path,
      previewPath: image.path,
      uploadPath: image.path,
      type: AppConstants.mediaTypeImage,
      isProcessing: true,
      progress: 0.0,
      preparedUploadSlot: _preparePostMediaUploadSlot(
        slotKey: draftId,
        contentType: 'image/webp',
      ),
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

      if (mounted &&
          !_updateMediaDraft(
            draft.id,
            (current) => current.copyWith(
              uploadPath: compressedFile.path,
              isProcessing: false,
              progress: 0.0,
            ),
          )) {
        _discardUnusedPreparedSlotsIfIdle();
      }
    } catch (_) {
      compressionCompleted = true;
      await progressSubscription.cancel();
      stopwatch.stop();

      if (mounted &&
          !_updateMediaDraft(
            draft.id,
            (current) => current.copyWith(
              isProcessing: false,
              progress: 0.0,
            ),
          )) {
        _discardUnusedPreparedSlotsIfIdle();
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

    final draftId = DateTime.now().microsecondsSinceEpoch.toString();
    final draft = _ComposerMediaDraft(
      id: draftId,
      originalPath: video.path,
      uploadPath: video.path,
      type: AppConstants.mediaTypeVideo,
      isProcessing: true,
      progress: 0.0,
      preparedUploadSlot: _preparePostMediaUploadSlot(
        slotKey: draftId,
        contentType: 'video/mp4',
      ),
      preparedThumbnailUploadSlot: _preparePostThumbnailUploadSlot(
        slotKey: '${draftId}_thumbnail',
        contentType: 'image/jpeg',
      ),
    );

    if (mounted) {
      setState(() {
        _selectedMedia.add(draft);
      });
    }

    _updateMediaProgress(draft.id, 0.0);

    try {
      final preparedVideo = await prepareVideoForPost(
        videoPath: video.path,
        onCompressionProgress: (p) {
          if (!mounted) return;
          _updateMediaProgress(draft.id, p.clamp(0.0, 1.0));
        },
      );

      if (!mounted) return;

      _updateMediaProgress(draft.id, 1.0);

      if (!_updateMediaDraft(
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
      )) {
        _discardUnusedPreparedSlotsIfIdle();
      }
    } catch (error) {
      if (!mounted) return;

      _removeMediaById(draft.id);
      showToast(
        error is CustomException
            ? error.message
            : ViewConstants.somethingWentWrong,
      );
    }
  }

  bool _updateMediaDraft(
    String id,
    _ComposerMediaDraft Function(_ComposerMediaDraft current) update,
  ) {
    final index = _selectedMedia.indexWhere((media) => media.id == id);
    if (index == -1 || !mounted) return false;

    setState(() {
      _selectedMedia[index] = update(_selectedMedia[index]);
    });

    return true;
  }

  void _updateMediaProgress(String id, double progress) {
    _updateMediaDraft(
      id,
      (current) => current.copyWith(progress: progress),
    );
  }

  void _removeMedia(int index) {
    if (!mounted) return;

    late final _ComposerMediaDraft removedDraft;
    setState(() {
      removedDraft = _selectedMedia.removeAt(index);
    });

    _recyclePreparedSlot(
      removedDraft.preparedUploadSlot,
      _unusedPreparedMediaSlots,
    );
    _recyclePreparedSlot(
      removedDraft.preparedThumbnailUploadSlot,
      _unusedPreparedThumbnailSlots,
    );
    _discardUnusedPreparedSlotsIfIdle();
  }

  void _removeMediaById(String id) {
    final index = _selectedMedia.indexWhere((media) => media.id == id);
    if (index == -1 || !mounted) return;

    late final _ComposerMediaDraft removedDraft;
    setState(() {
      removedDraft = _selectedMedia.removeAt(index);
    });

    _recyclePreparedSlot(
      removedDraft.preparedUploadSlot,
      _unusedPreparedMediaSlots,
    );
    _recyclePreparedSlot(
      removedDraft.preparedThumbnailUploadSlot,
      _unusedPreparedThumbnailSlots,
    );
    _discardUnusedPreparedSlotsIfIdle();
  }

  PreparedStorageUploadSlot? _preparePostMediaUploadSlot({
    required String slotKey,
    required String contentType,
  }) {
    return _prepareUploadSlot(
      pool: _unusedPreparedMediaSlots,
      contentType: contentType,
      filePathBuilder: (authId) => CommunityStoragePaths.postDraftMedia(
        authId: authId,
        draftId: slotKey,
      ),
    );
  }

  PreparedStorageUploadSlot? _preparePostThumbnailUploadSlot({
    required String slotKey,
    required String contentType,
  }) {
    return _prepareUploadSlot(
      pool: _unusedPreparedThumbnailSlots,
      contentType: contentType,
      filePathBuilder: (authId) => CommunityStoragePaths.postDraftThumbnail(
        authId: authId,
        draftId: slotKey,
      ),
    );
  }

  PreparedStorageUploadSlot? _prepareUploadSlot({
    required List<PreparedStorageUploadSlot> pool,
    required String contentType,
    required String Function(String authId) filePathBuilder,
  }) {
    final authId = context.read<AuthViewModel>().appUser?.authId;
    if (authId == null || authId.isEmpty) {
      return null;
    }

    final filePath = filePathBuilder(authId);
    final index = pool.lastIndexWhere(
      (slot) => slot.contentType == contentType,
    );
    if (index != -1) {
      return pool.removeAt(index);
    }

    return PreparedStorageUploadSlot(
      filePath: filePath,
      contentType: contentType,
      reservationFuture: _storageRepository.prepareUpload(
        bucket: AppConstants.communityStorageBucket,
        filePath: filePath,
        contentType: contentType,
      ),
    );
  }

  void _recyclePreparedSlot(
    PreparedStorageUploadSlot? slot,
    List<PreparedStorageUploadSlot> pool,
  ) {
    if (slot == null || _selectedMedia.isEmpty) {
      return;
    }

    pool.add(slot);
  }

  String _expectedUploadContentTypeForMediaDraft(_ComposerMediaDraft draft) {
    if (draft.isImage) {
      return 'image/webp';
    }

    return 'video/mp4';
  }

  void _discardUnusedPreparedSlotsIfIdle() {
    if (_selectedMedia.isNotEmpty) {
      return;
    }

    _unusedPreparedMediaSlots.clear();
    _unusedPreparedThumbnailSlots.clear();
  }

  void _requestContentFocus() {
    if (!_contentFocusNode.canRequestFocus || !mounted) return;

    if (_contentFocusNode.hasFocus) {
      SystemChannels.textInput.invokeMethod<void>('TextInput.show');
      return;
    }

    FocusScope.of(context).requestFocus(_contentFocusNode);
  }

  void _dismissComposerFocus() {
    final primaryFocus = FocusManager.instance.primaryFocus;
    if (primaryFocus != null) {
      primaryFocus.unfocus();
      return;
    }

    _contentFocusNode.unfocus();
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
  final PreparedStorageUploadSlot? preparedUploadSlot;
  final PreparedStorageUploadSlot? preparedThumbnailUploadSlot;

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
    this.preparedUploadSlot,
    this.preparedThumbnailUploadSlot,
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
    PreparedStorageUploadSlot? preparedUploadSlot,
    PreparedStorageUploadSlot? preparedThumbnailUploadSlot,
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
      preparedUploadSlot: preparedUploadSlot ?? this.preparedUploadSlot,
      preparedThumbnailUploadSlot:
          preparedThumbnailUploadSlot ?? this.preparedThumbnailUploadSlot,
    );
  }
}
