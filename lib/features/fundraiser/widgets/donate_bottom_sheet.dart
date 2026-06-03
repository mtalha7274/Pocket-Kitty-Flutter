import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:provider/provider.dart';

import '../../../config/router/app_router.dart';
import '../../../config/theme/base.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/extensions/double.dart';
import '../../../core/extensions/int.dart';
import '../../../viewmodels/providers/theme_provider.dart';
import '../models/fundraiser_model.dart';
import 'fundraiser_media_image.dart';

class DonateBottomSheet extends StatelessWidget {
  const DonateBottomSheet({
    super.key,
    required this.fundraiser,
  });

  static const String donatedResult = 'donated';

  final FundraiserModel fundraiser;

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().baseTheme;

    return Container(
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppConstants.radius24Px),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        AppConstants.gap20Px.w,
        AppConstants.gap12Px.h,
        AppConstants.gap20Px.w,
        AppConstants.gap20Px.h,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 44.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: theme.dividerColor,
                    borderRadius: BorderRadius.circular(
                      AppConstants.radiusMax,
                    ),
                  ),
                ),
              ),
              Gap(AppConstants.gap20Px.h),
              Row(
                children: [
                  FundraiserMediaImage(
                    imageReference: fundraiser.petImages.isNotEmpty
                        ? fundraiser.petImages.first
                        : null,
                    width: 58.d,
                    height: 58.d,
                    borderRadius:
                        BorderRadius.circular(AppConstants.radius12Px),
                  ),
                  Gap(AppConstants.gap12Px.w),
                  Expanded(
                    child: Text(
                      fundraiser.petName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: theme.primaryText,
                        fontSize: AppConstants.font22Px.f,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              Gap(AppConstants.gap16Px.h),
              Text(
                "Your donation goes directly to ${fundraiser.petName}'s owner. Please transfer to the bank details below and share the screenshot as proof.",
                style: TextStyle(
                  color: theme.onSurface,
                  fontSize: AppConstants.font14Px.f,
                  height: 1.35,
                ),
              ),
              Gap(AppConstants.gap20Px.h),
              _BankDetailsCard(theme: theme),
              Gap(AppConstants.gap20Px.h),
              ElevatedButton(
                onPressed: () {
                  AppRouter.pop(context, DonateBottomSheet.donatedResult);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.primary,
                  foregroundColor: theme.onPrimary,
                  padding: EdgeInsets.symmetric(
                    vertical: AppConstants.gap14Px.h,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      AppConstants.radiusMax,
                    ),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  'I Have Donated',
                  style: TextStyle(
                    fontSize: AppConstants.font16Px.f,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Gap(AppConstants.gap8Px.h),
              TextButton(
                onPressed: () => AppRouter.pop(context),
                child: Text(
                  'Cancel',
                  style: TextStyle(
                    color: theme.subText,
                    fontSize: AppConstants.font14Px.f,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BankDetailsCard extends StatelessWidget {
  const _BankDetailsCard({required this.theme});

  final BaseTheme theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(AppConstants.gap16Px.d),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(AppConstants.radius12Px),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Bank Details',
            style: TextStyle(
              color: theme.primaryText,
              fontSize: AppConstants.font16Px.f,
              fontWeight: FontWeight.w800,
            ),
          ),
          Gap(AppConstants.gap12Px.h),
          _BankDetailRow(
            theme: theme,
            label: 'Bank Name',
            value: 'Meezan Bank',
          ),
          _BankDetailRow(
            theme: theme,
            label: 'Account Title',
            value: 'Pocket Kitty Fundraiser',
          ),
          _BankDetailRow(
            theme: theme,
            label: 'Account Number',
            value: '1234567890',
          ),
          _BankDetailRow(
            theme: theme,
            label: 'IBAN',
            value: 'PK00MEZN0001234567890',
            showDivider: false,
          ),
        ],
      ),
    );
  }
}

class _BankDetailRow extends StatelessWidget {
  const _BankDetailRow({
    required this.theme,
    required this.label,
    required this.value,
    this.showDivider = true,
  });

  final BaseTheme theme;
  final String label;
  final String value;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: AppConstants.gap8Px.h),
      decoration: BoxDecoration(
        border: showDivider
            ? Border(bottom: BorderSide(color: theme.dividerColor))
            : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: TextStyle(
                color: theme.subText,
                fontSize: AppConstants.font12Px.f,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Gap(AppConstants.gap8Px.w),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: theme.primaryText,
                fontSize: AppConstants.font12Px.f,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
