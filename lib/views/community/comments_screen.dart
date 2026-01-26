import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:pet_assistant/config/router/app_router.dart';
import 'package:pet_assistant/core/constants/app_assets.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/core/constants/view_constants.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import 'package:pet_assistant/core/extensions/int.dart';
import 'package:pet_assistant/widgets/custom_app_bar.dart';
import 'package:pet_assistant/widgets/translated_text.dart';
import 'package:provider/provider.dart';

import '../../config/theme/fonts.dart';
import '../../viewmodels/providers/theme_provider.dart';
import '../../widgets/custom_drag_handle.dart';

class CommentsScreen extends StatefulWidget {
  const CommentsScreen({super.key});

  @override
  State<CommentsScreen> createState() => _CommentsScreenState();
}

class _CommentsScreenState extends State<CommentsScreen> {
  late final theme = context.read<ThemeProvider>().baseTheme;
  bool _isLoadingMore = true;
  final Set<int> _likedComments = {};

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _isLoadingMore = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<DraggableScrollableNotification>(
      onNotification: (notification) {
        if (notification.extent <= 0.0) {
          AppRouter.pop(context);
        }
        return false;
      },
      child: DraggableScrollableSheet(
        initialChildSize: 1.0,
        minChildSize: 0.0,
        maxChildSize: 1.0,
        snap: true,
        expand: false,
        builder: (context, scrollController) {
          return ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            child: Scaffold(
              backgroundColor: theme.surface,
              body: SafeArea(
                child: Column(
                  children: [
                    CustomDragHandle(),
                    CustomAppBar(title: ViewConstants.comments),
                    Expanded(
                      child: ListView.separated(
                        controller: scrollController,
                        padding: EdgeInsets.zero,
                        itemCount: 4 + (_isLoadingMore ? 1 : 0),
                        separatorBuilder: (context, index) => Divider(
                          height: 1,
                          thickness: 1,
                          color: theme.dividerColor.withAlpha(102),
                        ),
                        itemBuilder: (context, index) {
                          if (index == 4) {
                            return Padding(
                              padding: EdgeInsets.symmetric(
                                  vertical: AppConstants.gap12Px.h),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SizedBox(
                                    width: 14.w,
                                    height: 14.w,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: theme.subText,
                                    ),
                                  ),
                                  SizedBox(width: AppConstants.gap8Px.w),
                                  TranslatedText(
                                    ViewConstants.loadingMore,
                                    style: TextStyle(
                                      fontSize: AppConstants.font12Px.f,
                                      color: theme.subText,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }

                          switch (index) {
                            case 0:
                              return _buildCommentItem(
                                context,
                                commentId: 0,
                                initials: "DL",
                                name: "David Lee",
                                time: "1h",
                                comment:
                                    "Haha yes! My husky loves sleeping in small boxes like a cat. 😹",
                                likeCount: "12",
                                avatarColor: Colors.blue.shade100,
                                avatarTextColor: Colors.blue.shade600,
                              );
                            case 1:
                              return _buildCommentItem(
                                context,
                                commentId: 1,
                                imageUrl:
                                    "https://lh3.googleusercontent.com/aida-public/AB6AXuDNKoT0xzaBypUvDyIUj8f5sg1i6aCVi-rMqiT_ooLLxHUB-FPQMd9Gh21hoPe8xtiacnXkkzj4LdHuU_kwoRgXi3H28EZVhcZzO5cidaXedhMaH2JEcXLiomoD-MdyBKmHn9K3csq9fbzjYsvLG4nuK5kcyRgVDUC08TBodvzzNhEmGN3vqG4I9ebdBuRc6IXpXxaeGObxFDg2VuNj6eTVH7mcv7UjhcdDgHXxpHmBiSeI8QZLwt7S9s5wTumlFRxYC37-C2fJE54e",
                                name: "Emma Watson",
                                time: "45m",
                                comment:
                                    "Look at that guilty face though! He knows exactly what he's doing.",
                                likeCount: "5",
                              );
                            case 2:
                              return _buildCommentItem(
                                context,
                                commentId: 2,
                                initials: "JP",
                                name: "James P.",
                                time: "30m",
                                comment:
                                    "Laundry day is basically \"new bed day\" in our house.",
                                likeCount: "2",
                                avatarColor: Colors.green.shade100,
                                avatarTextColor: Colors.green.shade600,
                              );
                            case 3:
                              return _buildCommentItem(
                                context,
                                commentId: 3,
                                initials: "K",
                                name: "Katie",
                                time: "15m",
                                comment: "So cute!! 😍",
                                likeCount: "1",
                                avatarColor: Colors.purple.shade100,
                                avatarTextColor: Colors.purple.shade600,
                              );
                            default:
                              return const SizedBox.shrink();
                          }
                        },
                      ),
                    ),
                    _buildBottomInput(context)
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCommentItem(
    BuildContext context, {
    required int commentId,
    String? initials,
    String? imageUrl,
    required String name,
    required String time,
    required String comment,
    required String likeCount,
    Color? avatarColor,
    Color? avatarTextColor,
  }) {
    return Padding(
      padding: EdgeInsets.all(AppConstants.gap16Px.w),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36.w,
            height: 36.w,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: avatarColor ?? Colors.grey.shade200,
              image: imageUrl != null
                  ? DecorationImage(
                      image: NetworkImage(imageUrl),
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            alignment: Alignment.center,
            child: initials != null
                ? Text(
                    initials,
                    style: TextStyle(
                      color: avatarTextColor ?? Colors.grey.shade600,
                      fontWeight: FontWeight.bold,
                      fontSize: AppConstants.font12Px.f,
                    ),
                  )
                : null,
          ),
          SizedBox(width: AppConstants.gap12Px.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      name,
                      style: TextStyle(
                        fontSize: AppConstants.font14Px.f,
                        fontWeight: FontWeight.bold,
                        color: theme.primaryText,
                      ),
                    ),
                    SizedBox(width: AppConstants.gap6Px.w),
                    Text(
                      "• $time",
                      style: TextStyle(
                        fontSize: AppConstants.font12Px.f,
                        color: theme.subText,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: AppConstants.gap4Px.h),
                Text(
                  comment,
                  style: AppFonts.text,
                ),
                SizedBox(height: AppConstants.gap8Px.h),
                Row(
                  children: [
                    TranslatedText(
                      ViewConstants.reply,
                      style: TextStyle(
                        fontSize: AppConstants.font12Px.f,
                        fontWeight: FontWeight.w600,
                        color: theme.subText,
                      ),
                    ),
                    SizedBox(width: AppConstants.gap16Px.w),
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          if (_likedComments.contains(commentId)) {
                            _likedComments.remove(commentId);
                          } else {
                            _likedComments.add(commentId);
                          }
                        });
                      },
                      behavior: HitTestBehavior.opaque,
                      child: Row(
                        children: [
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            transitionBuilder: (child, animation) {
                              return ScaleTransition(
                                scale: animation,
                                child: child,
                              );
                            },
                            child: ColorFiltered(
                              key: ValueKey<bool>(
                                  _likedComments.contains(commentId)),
                              colorFilter: ColorFilter.mode(
                                _likedComments.contains(commentId)
                                    ? theme.primary
                                    : theme.subText.withAlpha(150),
                                BlendMode.srcIn,
                              ),
                              child: Image.asset(
                                _likedComments.contains(commentId)
                                    ? AppAssets.pawFilled
                                    : AppAssets.pawOutlined,
                                width: AppConstants.font14Px.w,
                                height: AppConstants.font14Px.h,
                              ),
                            ),
                          ),
                          SizedBox(width: AppConstants.gap6Px.w),
                          Text(
                            likeCount,
                            style: TextStyle(
                              fontSize: AppConstants.font12Px.f,
                              fontWeight: FontWeight.w500,
                              color: theme.subText.withAlpha(150),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomInput(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: AppConstants.gap16Px.w),
      decoration: BoxDecoration(
        color: theme.surface,
        border: Border(
          top: BorderSide(
            color: theme.dividerColor,
          ),
        ),
      ),
      alignment: Alignment.topCenter,
      child: Row(
        children: [
          Icon(
            Icons.image_outlined,
            size: AppConstants.font24Px.d,
            color: theme.subText.withAlpha(150),
          ),
          SizedBox(width: AppConstants.gap12Px.w),
          Expanded(
            child: Container(
              height: 56.h,
              padding: EdgeInsets.symmetric(horizontal: AppConstants.gap16Px.w),
              decoration: BoxDecoration(
                color: theme.inputBackground,
                borderRadius: BorderRadius.circular(AppConstants.radiusMax),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      onTapOutside: (event) {
                        FocusScope.of(context).unfocus();
                      },
                      decoration: InputDecoration(
                        hintText: ViewConstants.addCommentPlaceholder.tr(),
                        hintStyle: TextStyle(
                          color: theme.subText.withAlpha(150),
                          fontSize: AppConstants.font14Px.f,
                        ),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                      style: TextStyle(
                        color: theme.primaryText,
                        fontSize: AppConstants.font14Px.f,
                      ),
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.all(AppConstants.gap6Px.w),
                    decoration: BoxDecoration(
                      color: theme.primary.withAlpha(25),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.send,
                      size: AppConstants.font16Px.d,
                      color: theme.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
