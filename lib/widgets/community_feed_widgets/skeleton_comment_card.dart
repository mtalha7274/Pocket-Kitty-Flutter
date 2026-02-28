import 'package:flutter/material.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/extensions/double.dart';
import '../../../core/extensions/int.dart';
import '../skeleton_loader.dart';

class SkeletonCommentCard extends StatelessWidget {
  const SkeletonCommentCard({super.key, this.isReply = false});

  final bool isReply;

  @override
  Widget build(BuildContext context) {
    final avatarSize = (AppConstants.gap32Px + AppConstants.gap4Px).d;

    return Padding(
      padding: EdgeInsets.only(
        left: isReply ? 40.w + AppConstants.gap16Px.w : AppConstants.gap16Px.w,
        right: AppConstants.gap16Px.w,
        top: AppConstants.gap12Px.h,
        bottom: AppConstants.gap12Px.h,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonLoader(
            width: avatarSize,
            height: avatarSize,
          ),
          SizedBox(width: AppConstants.gap12Px.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    SkeletonLoader(
                      width: 96.w,
                      height: AppConstants.font14Px.h,
                    ),
                    SizedBox(width: AppConstants.gap6Px.w),
                    SkeletonLoader(
                      width: 44.w,
                      height: AppConstants.font12Px.h,
                    ),
                    const Spacer(),
                    if (!isReply)
                      SkeletonLoader(
                        width: 28.d,
                        height: AppConstants.gap10Px.d,
                      ),
                  ],
                ),
                SizedBox(height: AppConstants.gap8Px.h),
                SkeletonLoader(
                  width: double.infinity,
                  height: AppConstants.font14Px.h,
                ),
                SizedBox(height: AppConstants.gap6Px.h),
                SkeletonLoader(
                  width: isReply ? 180.w : 220.w,
                  height: AppConstants.font14Px.h,
                ),
                SizedBox(height: AppConstants.gap8Px.h),
                Row(
                  children: [
                    if (!isReply) ...[
                      SkeletonLoader(
                        width: 44.w,
                        height: AppConstants.font12Px.h,
                      ),
                      SizedBox(width: AppConstants.gap12Px.w),
                    ],
                    SkeletonLoader(
                      width: 32.w,
                      height: AppConstants.font12Px.h,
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
}
