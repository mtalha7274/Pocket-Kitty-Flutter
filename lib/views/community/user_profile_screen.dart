import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:provider/provider.dart';

import '../../config/router/app_router.dart';
import '../../config/theme/base.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/view_constants.dart';
import '../../core/extensions/double.dart';
import '../../core/extensions/int.dart';
import '../../core/resources/data_state.dart';
import '../../models/conversation_model.dart';
import '../../data/repositories/remote/posts/user_repository.dart';
import '../../viewmodels/auth_view_model.dart';
import '../../viewmodels/conversations_view_model.dart';
import '../../viewmodels/providers/theme_provider.dart';
import '../../viewmodels/user_profile_view_model.dart';
import '../chat/conversation_screen.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/profile_avatar.dart';
import '../../widgets/skeleton_loader.dart';
import '../../widgets/translated_text.dart';

class UserProfileScreen extends StatefulWidget {
  final int id;
  final String name;
  final String? photoUrl;
  final bool showChatButton;

  const UserProfileScreen({
    super.key,
    required this.id,
    required this.name,
    this.photoUrl,
    this.showChatButton = true,
  });

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  final UserProfileViewModel _viewModel = UserProfileViewModel();
  UserProfileData? _profileData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final result = await _viewModel.fetchProfile(widget.id);
    if (mounted) {
      setState(() {
        _isLoading = false;
        if (result is DataSuccess<UserProfileData>) {
          _profileData = result.data;
        }
      });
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

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().baseTheme;
    final currentUserId = context.watch<AuthViewModel>().appUser?.id;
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
            ),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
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
                              if (shouldShowChatButton)
                                buildChatButton(context, theme),
                            ],
                          ),
                          Gap(AppConstants.gap16Px.h),
                          Text(
                            widget.name,
                            style: TextStyle(
                              fontSize: AppConstants.font24Px.f,
                              fontWeight: FontWeight.w800,
                              color: theme.primaryText,
                              letterSpacing: -0.5,
                            ),
                          ),
                          Gap(AppConstants.gap12Px.h),
                          _buildBioSection(theme),
                          if (_isLoading ||
                              (_profileData?.bio != null &&
                                  (_profileData!.bio?.isNotEmpty ?? false)))
                            Gap(AppConstants.gap16Px.h),
                          _buildMetaRow(theme),
                          Gap(AppConstants.gap20Px.h),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBioSection(BaseTheme theme) {
    if (_isLoading) {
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
    if (_isLoading) {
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

  Widget buildContentSection(BaseTheme theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TranslatedText(
          ViewConstants.posts,
          style: TextStyle(
            fontSize: AppConstants.font18Px.f,
            fontWeight: FontWeight.w700,
            color: theme.primaryText,
          ),
        ),
        Gap(AppConstants.gap16Px.h),
        Center(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 40.h),
            child: TranslatedText(
              ViewConstants.noPostsYet,
              style: TextStyle(
                  color: theme.subText, fontSize: AppConstants.font14Px.f),
            ),
          ),
        )
      ],
    );
  }
}
