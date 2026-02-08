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
          const SkeletonLoader(
            width: 36,
            height: 36,
            borderRadius: 18,
          ),
          SizedBox(width: AppConstants.gap12Px.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const SkeletonLoader(
                      width: 100,
                      height: 14,
                      borderRadius: 4,
                    ),
                    SizedBox(width: AppConstants.gap6Px.w),
                    const SkeletonLoader(
                      width: 40,
                      height: 12,
                      borderRadius: 4,
                    ),
                  ],
                ),
                SizedBox(height: AppConstants.gap4Px.h),
                const SkeletonLoader(
                  width: double.infinity,
                  height: 14,
                  borderRadius: 4,
                ),
                SizedBox(height: AppConstants.gap4Px.h),
                const SkeletonLoader(
                  width: 180,
                  height: 14,
                  borderRadius: 4,
                ),
                SizedBox(height: AppConstants.gap8Px.h),
                Row(
                  children: [
                    if (!isReply) ...[
                      const SkeletonLoader(
                        width: 40,
                        height: 12,
                        borderRadius: 4,
                      ),
                      SizedBox(width: AppConstants.gap16Px.w),
                    ],
                    const SkeletonLoader(
                      width: 35,
                      height: 14,
                      borderRadius: 4,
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
