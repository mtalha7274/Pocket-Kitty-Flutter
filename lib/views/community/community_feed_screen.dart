import 'package:flutter/material.dart';
import '../../widgets/custom_refresh_indicator.dart';
import 'create_post_screen.dart';
import 'package:provider/provider.dart';
import '../../config/router/app_router.dart';
import '../../config/theme/base.dart';
import '../../core/constants/community_view_constants.dart';
import '../../core/constants/view_constants.dart';
import '../../core/extensions/int.dart';
import '../../models/post_models.dart';
import '../../viewmodels/community_feed_view_model.dart';
import '../../viewmodels/providers/theme_provider.dart';
import '../../widgets/community_view_widgets.dart';
import '../../widgets/translated_text.dart';
import '../../widgets/community_feed_widgets/post_card.dart';
import '../../viewmodels/auth_view_model.dart';

class CommunityFeedScreen extends StatefulWidget {
  const CommunityFeedScreen({super.key});

  @override
  State<CommunityFeedScreen> createState() => _CommunityFeedScreenState();
}

class _CommunityFeedScreenState extends State<CommunityFeedScreen> {
  final ScrollController _scrollController = ScrollController();
  int _selectedFilterIndex = 0;
  bool _hasLoadedInitialPosts = false;
  final List<String> _filters = [
    CommunityViewConstants.allPosts,
    CommunityViewConstants.funnyMoments,
    CommunityViewConstants.lostAndFound,
    CommunityViewConstants.memorial,
  ];

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    final authViewModel = context.read<AuthViewModel>();
    authViewModel.addListener(_onAuthStateChanged);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    final authViewModel = context.read<AuthViewModel>();
    authViewModel.removeListener(_onAuthStateChanged);
    super.dispose();
  }

  void _onAuthStateChanged() {
    if (!_hasLoadedInitialPosts) {
      _checkAndLoadPosts();
    }
  }

  void _checkAndLoadPosts() {
    final authViewModel = context.read<AuthViewModel>();
    if (authViewModel.authLoadingState == AuthLoadingState.fetched &&
        !_hasLoadedInitialPosts &&
        mounted) {
      _hasLoadedInitialPosts = true;
      final viewModel = context.read<CommunityFeedViewModel>();
      viewModel.loadPosts(refresh: true);
    }
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent * 0.9) {
      final viewModel = context.read<CommunityFeedViewModel>();
      final posts = viewModel.posts;
      if (posts.isNotEmpty) {
        viewModel.loadMoreIfNeeded(posts.length - 10);
      }
    }
  }

  PostTopic? _getTopicFromFilter(int index) {
    switch (index) {
      case 0:
        return null;
      case 1:
        return PostTopic.funnyMoment;
      case 2:
        return PostTopic.lostAndFound;
      case 3:
        return PostTopic.memorial;
      default:
        return null;
    }
  }

  Future<void> _onRefresh(CommunityFeedViewModel viewModel) async {
    final topic = _getTopicFromFilter(_selectedFilterIndex);
    await viewModel.loadPosts(topic: topic, refresh: false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().baseTheme;
    return Scaffold(
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Container(
              color: theme.surface,
              child: CommunityFilterChips(
                items: _filters,
                selectedIndex: _selectedFilterIndex,
                onSelected: (index) {
                  setState(() => _selectedFilterIndex = index);
                  final viewModel = context.read<CommunityFeedViewModel>();
                  viewModel.loadPosts(
                    topic: _getTopicFromFilter(index),
                    refresh: true,
                  );
                },
                height: 56.h,
              ),
            ),
          ),
          Expanded(
            child: Consumer<CommunityFeedViewModel>(
              builder: (context, viewModel, child) {
                if (viewModel.isLoading && viewModel.posts.isEmpty) {
                  return Center(
                    child: CircularProgressIndicator(
                      color: theme.primary,
                    ),
                  );
                }

                if (viewModel.posts.isEmpty && !viewModel.isLoading) {
                  return CustomRefreshIndicator(
                    onRefresh: () => _onRefresh(viewModel),
                    child: Center(
                      child: TranslatedText(
                        ViewConstants.noPosts,
                        style: theme.themeData.textTheme.bodyMedium?.copyWith(
                          color: theme.subText,
                        ),
                      ),
                    ),
                  );
                }

                return _buildFeed(theme, viewModel);
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          AppRouter.push(context, const CreatePostScreen());
        },
        shape: CircleBorder(),
        backgroundColor: theme.primary,
        child: Icon(
          Icons.add,
          color: theme.white,
          size: 32.d,
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  Widget _buildFeed(BaseTheme theme, CommunityFeedViewModel viewModel) {
    final posts = viewModel.posts;

    return RefreshIndicator(
      onRefresh: () => _onRefresh(viewModel),
      child: ListView.separated(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        itemCount: posts.length + (viewModel.isLoadingMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= posts.length) {
            return Container(
              height: 56.h,
              alignment: Alignment.center,
              child: CircularProgressIndicator(
                color: theme.primary,
              ),
            );
          }

          final post = posts[index];

          return PostCard(
            post: post,
            viewModel: viewModel,
          );
        },
        separatorBuilder: (context, index) {
          if (index >= posts.length) return SizedBox.shrink();
          return Divider(
            height: 1,
            thickness: 1,
            color: theme.dividerColor,
          );
        },
      ),
    );
  }
}
