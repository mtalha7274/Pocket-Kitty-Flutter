import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:provider/provider.dart';

import '../../config/router/app_router.dart';
import '../../config/theme/base.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/view_constants.dart';
import '../../core/extensions/double.dart';
import '../../core/utils/enums.dart';
import '../../core/extensions/int.dart';
import '../../core/resources/data_state.dart';
import '../../core/utils/ui_utils.dart';
import '../../models/conversation_model.dart';
import '../../models/post_models.dart';
import '../../data/repositories/remote/posts/user_repository.dart';
import '../../viewmodels/auth_view_model.dart';
import '../../viewmodels/community_feed_view_model.dart';
import '../../viewmodels/conversations_view_model.dart';
import '../../viewmodels/providers/theme_provider.dart';
import '../../viewmodels/user_profile_view_model.dart';
import '../chat/conversation_screen.dart';
import 'report_content_screen.dart';
import '../sheets/post_options_sheet.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/community_feed_widgets/post_card.dart';
import '../../widgets/community_feed_widgets/skeleton_post_card.dart';
import '../../widgets/popups/native_popup.dart';
import '../../widgets/profile_avatar.dart';
import '../../widgets/skeleton_loader.dart';
import '../../widgets/translated_text.dart';
import '../../widgets/user_tier_badge.dart';

class UserProfileScreen extends StatefulWidget {
  final int id;
  final String name;
  final String? photoUrl;
  final bool showChatButton;
  final UserTier? authorTier;

  const UserProfileScreen({
    super.key,
    required this.id,
    required this.name,
    this.photoUrl,
    this.showChatButton = true,
    this.authorTier,
  });

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  late final UserProfileViewModel _viewModel;
  final ScrollController _scrollController = ScrollController();
  UserProfileData? _profileData;
  bool _isLoadingProfile = true;

  @override
  void initState() {
    super.initState();
    _viewModel = UserProfileViewModel(userId: widget.id);
    _scrollController.addListener(_onScroll);
    _loadInitialContent();
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _loadInitialContent() async {
    final profileFuture = _viewModel.fetchProfile();
    final postsFuture = _viewModel.loadUserPosts();

    final result = await profileFuture;
    await postsFuture;

    if (!mounted) return;

    setState(() {
      _isLoadingProfile = false;
      if (result is DataSuccess<UserProfileData>) {
        _profileData = result.data;
      }
    });
  }

  Future<void> _refreshPosts() async {
    await _viewModel.refreshUserPosts();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;

    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent * 0.9) {
      if (_viewModel.userPosts.isNotEmpty) {
        unawaited(_viewModel.loadMoreUserPosts());
      }
    }
  }

  Future<void> _onChatPressed(BuildContext context) async {
    final appUser = context.read<AuthViewModel>().appUser;
    final currentUserId = appUser?.id;
    if (appUser == null ||
        currentUserId == null ||
        currentUserId == widget.id) {
      return;
    }
    final conversationsViewModel = context.read<ConversationsViewModel>();
    final draftConversation = ConversationModel(
      id: -widget.id,
      participant1Id: currentUserId,
      participant2Id: widget.id,
      lastMessageAt: DateTime.now(),
      createdAt: DateTime.now(),
      participant1Name: appUser.name,
      participant1Avatar: appUser.photoUrl,
      participant2Name: widget.name.trim().isEmpty
          ? ViewConstants.unknown.tr()
          : widget.name.trim(),
      participant2Avatar: widget.photoUrl,
    );

    await AppRouter.push(
      context,
      ConversationScreen(
        conversation: draftConversation,
        conversationResolver: () =>
            conversationsViewModel.getOrCreateConversation(
          currentUserId: currentUserId,
          otherUserId: widget.id,
        ),
      ),
    );
  }

  Future<void> _openReportUserScreen(BuildContext context) async {
    await AppRouter.push(
      context,
      ReportContentScreen(
        title: ViewConstants.reportUser,
        prompt: ViewConstants.reportUserPrompt,
        successTitle: ViewConstants.userReported,
        onSubmit: (reason, description) => _viewModel.reportUser(
          ReportUserRequest(
            reportedUserId: widget.id,
            reason: reason,
            description: description,
          ),
        ),
      ),
    );
  }

  Future<void> _handleBlockUser() async {
    final feedViewModel = context.read<CommunityFeedViewModel>();
    final result = await _viewModel.blockUser();
    if (!mounted) return;

    if (result is DataSuccess) {
      showToast(ViewConstants.userBlocked);
      AppRouter.pop(context);
      unawaited(feedViewModel.refreshCurrentFeed());
      return;
    }

    showToast(result.error ?? ViewConstants.somethingWentWrong);
  }

  void _showOptionsSheet(BuildContext context) {
    final parentContext = context;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => PostOptionsSheet(
        actions: [
          PostOptionsAction(
            title: ViewConstants.reportUser,
            icon: Icons.flag_outlined,
            onTap: () {
              unawaited(_openReportUserScreen(parentContext));
            },
          ),
          PostOptionsAction(
            title: ViewConstants.blockUser,
            icon: Icons.block_outlined,
            foregroundColor: Colors.red,
            iconBackgroundColor: Colors.red.withAlpha(26),
            onTap: () {
              showNativePopup(
                parentContext,
                title: ViewConstants.blockUser,
                description: ViewConstants.blockUserDescription,
                secondaryActionTitle: ViewConstants.cancel,
                primaryActionTitle: ViewConstants.blockUser,
                secondaryAction: () => AppRouter.pop(parentContext),
                primaryAction: () {
                  unawaited(_handleBlockUser());
                  AppRouter.pop(parentContext);
                },
              );
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().baseTheme;
    final currentUserId = context.watch<AuthViewModel>().appUser?.id;
    final shouldShowOptions =
        currentUserId != null && currentUserId != widget.id;
    final shouldShowChatButton = widget.showChatButton &&
        currentUserId != null &&
        currentUserId != widget.id;

    return Scaffold(
      backgroundColor: theme.background,
      body: SafeArea(
        child: Column(
          children: [
            CustomAppBar(
              title: ViewConstants.profile,
              showBottomBorder: false,
              rightAction: shouldShowOptions
                  ? Icon(
                      Icons.more_horiz,
                      color: theme.subText,
                      size: 22.d,
                    )
                  : null,
              onRightTap:
                  shouldShowOptions ? () => _showOptionsSheet(context) : null,
            ),
            Expanded(
              child: AnimatedBuilder(
                animation: _viewModel.postsFeedViewModel,
                builder: (context, child) {
                  return RefreshIndicator(
                    onRefresh: _refreshPosts,
                    child: CustomScrollView(
                      controller: _scrollController,
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        SliverToBoxAdapter(
                          child: _buildProfileHeader(
                            context,
                            theme,
                            shouldShowChatButton,
                          ),
                        ),
                        ..._buildPostSlivers(theme),
                        SliverToBoxAdapter(
                          child: SizedBox(
                            height: MediaQuery.paddingOf(context).bottom,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBioSection(BaseTheme theme) {
    if (_isLoadingProfile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonLoader(
            width: double.infinity,
            height: 14.h,
          ),
          Gap(AppConstants.gap8Px.h),
          SkeletonLoader(
            width: 200.w,
            height: 14.h,
          ),
        ],
      );
    }
    final bio = _profileData?.bio;
    if (bio == null || bio.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          bio,
          style: TextStyle(
            fontSize: 15.f,
            color: theme.primaryText.withAlpha(220),
            height: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _buildMetaRow(BaseTheme theme) {
    if (_isLoadingProfile) {
      return Row(
        children: [
          SkeletonLoader(
            width: 120.w,
            height: 16.h,
          ),
          Gap(AppConstants.gap16Px.w),
          SkeletonLoader(
            width: 100.w,
            height: 16.h,
          ),
        ],
      );
    }
    final location = _profileData?.location ?? '';
    final joinedAt = _profileData?.joinedAt;
    final joinedDate = joinedAt != null
        ? '${ViewConstants.joined.tr()} ${DateFormat.yMMM(context.locale.toString()).format(joinedAt)}'
        : '';
    return Row(
      children: [
        if (location.isNotEmpty)
          _buildMetaItem(
            theme,
            Icons.location_on_outlined,
            location,
          ),
        if (location.isNotEmpty && joinedDate.isNotEmpty)
          Gap(AppConstants.gap16Px.w),
        if (joinedDate.isNotEmpty)
          _buildMetaItem(
            theme,
            Icons.calendar_month_outlined,
            joinedDate,
          ),
      ],
    );
  }

  Widget _buildProfileHeader(
    BuildContext context,
    BaseTheme theme,
    bool shouldShowChatButton,
  ) {
    final bio = _profileData?.bio;
    final shouldShowBioGap =
        _isLoadingProfile || (bio != null && bio.isNotEmpty);

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppConstants.gap20Px.w,
        vertical: AppConstants.gap20Px.h,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              ProfileAvatar(
                url: widget.photoUrl,
                size: 80.d,
              ),
              if (shouldShowChatButton) buildChatButton(context, theme),
            ],
          ),
          Gap(AppConstants.gap16Px.h),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                widget.name,
                style: TextStyle(
                  fontSize: AppConstants.font24Px.f,
                  fontWeight: FontWeight.w800,
                  color: theme.primaryText,
                  letterSpacing: -0.5,
                ),
              ),
              if (widget.authorTier != null) ...[
                Gap(AppConstants.gap2Px.w),
                UserTierBadge(
                  tier: widget.authorTier!,
                  iconSize: 22.d,
                ),
              ]
            ],
          ),
          Gap(AppConstants.gap12Px.h),
          _buildBioSection(theme),
          if (shouldShowBioGap) Gap(AppConstants.gap16Px.h),
          _buildMetaRow(theme),
          Gap(AppConstants.gap20Px.h),
        ],
      ),
    );
  }

  List<Widget> _buildPostSlivers(BaseTheme theme) {
    if (_viewModel.isLoadingPosts && _viewModel.userPosts.isEmpty) {
      return [
        SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) => SkeletonPostCard(
              showDivider: index < 1,
            ),
            childCount: 2,
          ),
        ),
      ];
    }

    if (_viewModel.userPosts.isEmpty && !_viewModel.isLoadingPosts) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: TranslatedText(
              ViewConstants.noPosts,
              style: theme.themeData.textTheme.bodyMedium?.copyWith(
                color: theme.subText,
              ),
            ),
          ),
        ),
      ];
    }

    return [
      SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final post = _viewModel.userPosts[index];

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                PostCard(
                  post: post,
                  viewModel: _viewModel.postsFeedViewModel,
                ),
                if (index < _viewModel.userPosts.length - 1)
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: theme.dividerColor,
                  ),
              ],
            );
          },
          childCount: _viewModel.userPosts.length,
        ),
      ),
      if (_viewModel.isLoadingMorePosts)
        SliverToBoxAdapter(
          child: Container(
            height: 44.h,
            alignment: Alignment.center,
            child: SizedBox(
              height: 24.d,
              width: 24.d,
              child: CircularProgressIndicator(
                color: theme.primary,
              ),
            ),
          ),
        ),
    ];
  }

  Widget buildChatButton(BuildContext context, BaseTheme theme) {
    return SizedBox(
      height: 36.h,
      child: ElevatedButton.icon(
        onPressed: () => _onChatPressed(context),
        icon: Icon(
          Icons.mail_outline_rounded,
          size: 18.d,
          color: theme.background,
        ),
        label: TranslatedText(
          ViewConstants.message,
          style: TextStyle(
            fontSize: AppConstants.font14Px.f,
            fontWeight: FontWeight.w700,
            color: theme.background,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: theme.primaryText,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(100),
          ),
          padding: EdgeInsets.symmetric(horizontal: AppConstants.gap20Px.w),
        ),
      ),
    );
  }

  Widget _buildMetaItem(BaseTheme theme, IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16.d, color: theme.subText),
        Gap(AppConstants.gap6Px.w),
        Text(
          text,
          style: TextStyle(
            fontSize: AppConstants.font14Px.f,
            fontWeight: FontWeight.w400,
            color: theme.subText,
          ),
        ),
      ],
    );
  }
}
