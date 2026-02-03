import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';
import '../../core/extensions/double.dart';
import 'skeleton_loader.dart';

class SkeletonPostCard extends StatelessWidget {
  const SkeletonPostCard({super.key, this.showDivider = true});

  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
                  const SkeletonLoader(
                    width: 40,
                    height: 40,
                    borderRadius: 20,
                  ),
                  SizedBox(width: AppConstants.gap12Px.w),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SkeletonLoader(
                        width: 120,
                        height: 14,
                        borderRadius: 4,
                      ),
                      SizedBox(height: AppConstants.gap4Px.h),
                      const SkeletonLoader(
                        width: 80,
                        height: 12,
                        borderRadius: 4,
                      ),
                    ],
                  ),
                ],
              ),
              const SkeletonLoader(
                width: 20,
                height: 10,
                borderRadius: 2,
              ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: AppConstants.gap16Px.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SkeletonLoader(
                width: double.infinity,
                height: 14,
                borderRadius: 4,
              ),
              SizedBox(height: AppConstants.gap4Px.h),
              const SkeletonLoader(
                width: 250,
                height: 14,
                borderRadius: 4,
              ),
              SizedBox(height: AppConstants.gap4Px.h),
              const SkeletonLoader(
                width: 180,
                height: 14,
                borderRadius: 4,
              ),
            ],
          ),
        ),
        SizedBox(height: AppConstants.gap12Px.h),
        SkeletonLoader(
          width: double.infinity,
          height: screenWidth,
          borderRadius: 0,
        ),
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: AppConstants.gap16Px.w,
            vertical: AppConstants.gap12Px.h,
          ),
          child: Row(
            children: [
              const SkeletonLoader(
                width: 65,
                height: 32,
                borderRadius: 16,
              ),
              SizedBox(width: AppConstants.gap16Px.w),
              const SkeletonLoader(
                width: 65,
                height: 32,
                borderRadius: 16,
              ),
            ],
          ),
        ),
        if (showDivider)
          SkeletonLoader(
            height: 1,
            width: double.infinity,
          ),
      ],
    );
  }
}
