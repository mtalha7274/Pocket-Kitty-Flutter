import 'package:flutter/material.dart';
import 'package:pet_assistant/core/utils/responsive.dart';
import 'package:pet_assistant/widgets/pet_app_bar.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_assets.dart';
import '../../core/constants/community_view_constants.dart';
import '../../core/extensions/context.dart';
import '../../core/extensions/double.dart';
import '../../core/extensions/int.dart';
import '../../widgets/translated_text.dart';

class CommunityFeedScreen extends StatefulWidget {
  const CommunityFeedScreen({super.key});

  @override
  State<CommunityFeedScreen> createState() => _CommunityFeedScreenState();
}

class _CommunityFeedScreenState extends State<CommunityFeedScreen> {
  int _selectedFilterIndex = 0;
  final List<String> _filters = [
    CommunityViewConstants.allPosts,
    CommunityViewConstants.funnyMoments,
    CommunityViewConstants.lostAndFound,
    CommunityViewConstants.memorial,
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            PetAppBar(
              title: "Buddy",
              subtitle: "Golden Retriever, 2 Years",
              avatarAssetPath: AppAssets.petAvatar,
            ),
            SliverToBoxAdapter(child: _buildFilters()),
            _buildFeed(),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {},
        shape: CircleBorder(),
        backgroundColor: context.theme.primary,
        child: Icon(
          Icons.add,
          color: context.theme.white,
          size: 32.d,
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  Widget _buildFilters() {
    return Container(
      height: 56.h,
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: context.theme.dividerColor)),
      ),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: AppConstants.gap16Px.w),
        separatorBuilder: (context, index) {
          return SizedBox(width: AppConstants.gap8Px.w);
        },
        itemCount: _filters.length,
        itemBuilder: (context, index) {
          final isSelected = _selectedFilterIndex == index;
          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              GestureDetector(
                onTap: () => setState(() => _selectedFilterIndex = index),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppConstants.gap16Px.w,
                    vertical: AppConstants.gap6Px.h,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? context.theme.primary
                        : context.theme.surface,
                    borderRadius:
                        BorderRadius.circular(AppConstants.radius24Px),
                    border: Border.all(
                      color: isSelected
                          ? Colors.transparent
                          : context.theme.dividerColor,
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: context.theme.primary.withAlpha(77),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Center(
                    child: TranslatedText(
                      _filters[index],
                      style:
                          context.theme.themeData.textTheme.bodySmall?.copyWith(
                        color:
                            isSelected ? Colors.white : context.theme.subText,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFeed() {
    final itemCount = 3;
    return SliverList.separated(
      itemCount: itemCount,
      itemBuilder: (context, index) {
        return _buildPostCard(index);
      },
      separatorBuilder: (context, index) {
        return Divider(
          height: 1,
          thickness: 1,
          color: context.theme.dividerColor,
        );
      },
    );
  }

  Widget _buildPostCard(int index) {
    final names = ["Sarah Jenkins", "Mike Davis", "Emily Liu"];
    final times = ["2h ago", "5h ago", "Yesterday"];
    final tags = [
      CommunityViewConstants.funnyMoment,
      CommunityViewConstants.lostPet,
      CommunityViewConstants.memorial,
    ];
    final tagColors = [Colors.teal, Colors.red, Colors.purple];
    final contents = [
      "Max decided the laundry basket is his new bed today. He refuses to use his expensive orthopedic bed! 🧺🐶 Has anyone else's dog done this?",
      "PLEASE HELP! My cat Whiskers got out near Maple Street this morning. She's very shy but food motivated. Please DM me if you see her! 😿",
      "\"Thinking of my sweet Bella today. It's been exactly a year since she crossed the rainbow bridge. The house is still too quiet without her tippy taps. Miss you every day, sweet girl.\" 🕊️💜"
    ];
    final images = [
      "https://lh3.googleusercontent.com/aida-public/AB6AXuCQxVM-UFtgtF67bH1kxTg8Pw99AINEY90grolCEbxxHbNrpAifljGVjV-wcbbzM8zzW1L7ss_4zFaxea4rByYBws8yuchhPIOChYeJ1UdtrdNseSJ318qmNpQe8nPp_7KWYEl46pxP5cqiGG3fCT8E7oSJNg_kdVWoJDq7t40ApEPx3Ia4AVI0pFk11t4qdxBuym6bsMgNc-oJhIa_tkYFEHnqjHh-FJAH1WJ_sR-hqPXUadGlMWiDI7aFwvxjwXxq-ipoJrkZSnOv",
      "https://lh3.googleusercontent.com/aida-public/AB6AXuDaXDWO55NHm0I90qmWgwoJtjCd4d6s7AYYG1n0qlZmwLLGUsaPeE3VqUP5RaA6WPkBTRu1y7pJICV0iirOOP2y1Uyf1Xy6Ty09OlLZMD3v0zWuw1P26hXqHqYDuspMTri-z7ud1tcs1pXJl3ldBMthaZJji9OMnMGg1UUlVPT8jy2E7qJxm7jfLAMIZbzHD3Dq8m2FdaOoRHtF6M_4iSuEc8IUbCfcdclSAOler7dKq5Fvu_SrnNLVOJwVHSyl3WdTKZVfHh4M0fYC",
      null
    ];
    final avatars = ["SJ", "MD", "EL"];
    final avatarColors = [
      Colors.orange[100],
      Colors.blue[100],
      Colors.purple[100]
    ];
    final avatarTextColors = [
      Colors.orange[800],
      Colors.blue[800],
      Colors.purple[800]
    ];

    return Container(
      color: context.theme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Post Header
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: AppConstants.gap16Px.w,
              vertical: AppConstants.gap16Px.h,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40.r,
                      height: 40.r,
                      decoration: BoxDecoration(
                        color: avatarColors[index],
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          avatars[index],
                          style: TextStyle(
                            color: avatarTextColors[index],
                            fontWeight: FontWeight.bold,
                            fontSize: AppConstants.font14Px.f,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: AppConstants.gap12Px.w),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          names[index],
                          style: context.theme.themeData.textTheme.titleSmall
                              ?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: context.theme.primaryText,
                          ),
                        ),
                        Row(
                          children: [
                            Text(
                              "${times[index]} • ",
                              style: context.theme.themeData.textTheme.bodySmall
                                  ?.copyWith(
                                color: context.theme.subText,
                                fontSize: AppConstants.font12Px.f,
                              ),
                            ),
                            TranslatedText(
                              tags[index],
                              style: context.theme.themeData.textTheme.bodySmall
                                  ?.copyWith(
                                color: tagColors[index],
                                fontWeight: FontWeight.bold,
                                fontSize: AppConstants.font12Px.f,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
                IconButton(
                  icon: Icon(Icons.more_horiz, color: context.theme.subText),
                  onPressed: () {},
                ),
              ],
            ),
          ),

          // Content
          Padding(
            padding: EdgeInsets.symmetric(horizontal: AppConstants.gap16Px.w),
            child: Text(
              contents[index],
              style: context.theme.themeData.textTheme.bodyMedium?.copyWith(
                color: context.theme.primaryText,
                height: 1.5,
              ),
            ),
          ),
          SizedBox(height: AppConstants.gap12Px.h),

          // Image
          if (images[index] != null)
            Container(
              constraints: BoxConstraints(
                  maxHeight: Responsive.designScreenHeight.h,
                  maxWidth: Responsive.designScreenWidth.w),
              color: context.theme.surface,
              child: Stack(
                children: [
                  Image.network(
                    images[index]!,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Center(
                        child: Icon(Icons.broken_image,
                            color: context.theme.subText)),
                  ),
                  if (index == 1)
                    Positioned(
                      bottom: AppConstants.gap12Px.h,
                      left: AppConstants.gap12Px.w,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: AppConstants.gap12Px.w,
                            vertical: AppConstants.gap4Px.h),
                        decoration: BoxDecoration(
                          color: Colors.black.withAlpha(153),
                          borderRadius:
                              BorderRadius.circular(AppConstants.radius24Px),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.location_on,
                                color: Colors.white,
                                size: AppConstants.gap14Px.r),
                            SizedBox(width: AppConstants.gap4Px.w),
                            Text(
                              "Maple Street Area",
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: AppConstants.font12Px.f,
                                  fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),

          // Actions
          Padding(
            padding: EdgeInsets.all(AppConstants.gap16Px.r),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    _buildActionButton(Icons.pets, "124", Colors.red),
                    SizedBox(width: AppConstants.gap24Px.w),
                    _buildActionButton(
                        Icons.chat_bubble_outline, "42", Colors.blue),
                  ],
                ),
                Icon(Icons.share,
                    color: context.theme.subText,
                    size: AppConstants.font22Px.r),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(IconData icon, String label, Color color) {
    return Row(
      children: [
        Icon(icon, color: context.theme.subText, size: AppConstants.gap24Px.r),
        SizedBox(width: AppConstants.gap8Px.w),
        Text(
          label,
          style: context.theme.themeData.textTheme.titleSmall?.copyWith(
            color: context.theme.subText,
            fontWeight: FontWeight.bold,
            fontSize: AppConstants.font12Px.f,
          ),
        ),
      ],
    );
  }
}
