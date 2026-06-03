import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:provider/provider.dart';

import '../../../config/router/app_router.dart';
import '../../../config/theme/base.dart';
import '../../../config/theme/fonts.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/view_constants.dart';
import '../../../core/extensions/double.dart';
import '../../../core/extensions/int.dart';
import '../../../core/utils/ui_utils.dart';
import '../../../viewmodels/providers/theme_provider.dart';
import '../../../views/sheets/post_options_sheet.dart';
import '../../../widgets/link_rich_text.dart';
import '../../../widgets/popups/native_popup.dart';
import '../../../widgets/translated_text.dart';
import '../models/fundraiser_model.dart';
import 'donate_bottom_sheet.dart';
import 'fundraiser_media_image.dart';

class FundraiserCard extends StatefulWidget {
  const FundraiserCard({
    super.key,
    required this.fundraiser,
    this.onHide,
    this.onReport,
    this.onBlockOwner,
  });

  final FundraiserModel fundraiser;
  final VoidCallback? onHide;
  final VoidCallback? onReport;
  final VoidCallback? onBlockOwner;

  @override
  State<FundraiserCard> createState() => _FundraiserCardState();
}

class _FundraiserCardState extends State<FundraiserCard> {
  static const int _collapsedPreviewLines = 3;

  bool _isExpanded = false;

  FundraiserModel get fundraiser => widget.fundraiser;

  Future<void> _openDonateSheet() async {
    final result = await showModalSheet(
      context: context,
      content: DonateBottomSheet(fundraiser: fundraiser),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );

    if (!mounted || result != DonateBottomSheet.donatedResult) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Thank you! Your kindness means the world to ${fundraiser.petName} 🐾',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _openOptions() {
    showModalSheet(
      context: context,
      content: PostOptionsSheet(
        actions: [
          if (widget.onHide != null)
            PostOptionsAction(
              title: ViewConstants.hideFundraiser,
              icon: Icons.visibility_off_outlined,
              onTap: widget.onHide!,
            ),
          if (widget.onReport != null)
            PostOptionsAction(
              title: ViewConstants.reportFundraiser,
              icon: Icons.flag_outlined,
              onTap: widget.onReport!,
            ),
          if (widget.onBlockOwner != null)
            PostOptionsAction(
              title: ViewConstants.blockOwner,
              icon: Icons.block_outlined,
              foregroundColor: Colors.red,
              iconBackgroundColor: Colors.red.withAlpha(26),
              onTap: _confirmBlockOwner,
            ),
        ],
      ),
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
    );
  }

  void _confirmBlockOwner() {
    showNativePopup(
      context,
      title: ViewConstants.blockOwner,
      description: ViewConstants.blockOwnerDescription,
      secondaryActionTitle: ViewConstants.cancel,
      primaryActionTitle: ViewConstants.blockOwner,
      secondaryAction: () => AppRouter.pop(context),
      primaryAction: () {
        AppRouter.pop(context);
        widget.onBlockOwner?.call();
      },
    );
  }

  void _openVetProof() {
    AppRouter.push(
      context,
      FundraiserProofViewer(
        proofReference: fundraiser.vetProofImage,
        petName: fundraiser.petName,
      ),
      transition: RouteTransition.fade,
    );
  }

  void _toggleExpansion() {
    setState(() {
      _isExpanded = !_isExpanded;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().baseTheme;

    return Container(
      color: theme.surface,
      padding: EdgeInsets.symmetric(vertical: AppConstants.gap14Px.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: AppConstants.gap16Px.w),
            child: _buildHeader(theme),
          ),
          Gap(AppConstants.gap12Px.h),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: AppConstants.gap16Px.w),
            child: _buildExpandableText(context, theme),
          ),
          if (fundraiser.petImages.isNotEmpty) ...[
            Gap(AppConstants.gap12Px.h),
            _FundraiserMediaStrip(images: fundraiser.petImages),
          ],
          Gap(AppConstants.gap12Px.h),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: AppConstants.gap16Px.w),
            child: _buildProofAndMetaRow(theme),
          ),
          Gap(AppConstants.gap14Px.h),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: AppConstants.gap16Px.w),
            child: _ProgressSection(fundraiser: fundraiser),
          ),
          Gap(AppConstants.gap14Px.h),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: AppConstants.gap16Px.w),
            child: _DonateButton(theme: theme, onTap: _openDonateSheet),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BaseTheme theme) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _OwnerInitialAvatar(name: fundraiser.postedBy),
        Gap(AppConstants.gap10Px.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                fundraiser.postedBy,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: theme.primaryText,
                  fontSize: AppConstants.font14Px.f,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Gap(AppConstants.gap2Px.h),
              Text(
                '${fundraiser.petName} - ${_formatPostedDate(fundraiser.postedAt)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: theme.subText,
                  fontSize: AppConstants.font12Px.f,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: _openOptions,
          icon: Icon(
            Icons.more_horiz,
            color: theme.subText,
            size: 24.d,
          ),
          padding: EdgeInsets.zero,
          constraints: BoxConstraints(
            minWidth: 36.d,
            minHeight: 36.d,
          ),
        ),
      ],
    );
  }

  Widget _buildExpandableText(BuildContext context, BaseTheme theme) {
    final title = fundraiser.title.trim();
    final content = fundraiser.description.trim();
    final hasTitle = title.isNotEmpty;
    final hasContent = content.isNotEmpty;

    if (!hasTitle && !hasContent) {
      return const SizedBox.shrink();
    }

    final contentWidth =
        MediaQuery.sizeOf(context).width - (AppConstants.gap16Px.w * 2);
    final titleStyle = AppFonts.text.copyWith(
      fontSize: AppConstants.font18Px.f,
      fontWeight: FontWeight.w800,
      color: theme.primaryText,
      height: 1.25,
    );
    final bodyStyle = AppFonts.text.copyWith(
      fontSize: AppConstants.font14Px.f,
      color: theme.primaryText,
      height: 1.35,
    );

    final titleMetrics = hasTitle
        ? _measureTextLayout(
            text: title,
            style: titleStyle,
            maxWidth: contentWidth,
            maxLines: _collapsedPreviewLines,
          )
        : const _TextLayoutMetrics.empty();
    final titleVisibleLines = hasTitle
        ? titleMetrics.lineCount.clamp(0, _collapsedPreviewLines).toInt()
        : 0;
    final remainingContentLines = (_collapsedPreviewLines - titleVisibleLines)
        .clamp(0, _collapsedPreviewLines)
        .toInt();
    final contentMetrics = hasContent && remainingContentLines > 0
        ? _measureTextLayout(
            text: content,
            style: bodyStyle,
            maxWidth: contentWidth,
            maxLines: remainingContentLines,
          )
        : const _TextLayoutMetrics.empty();

    final titleOverflows = hasTitle && titleMetrics.didExceedMaxLines;
    final contentOverflows = hasContent &&
        (remainingContentLines == 0 || contentMetrics.didExceedMaxLines);
    final shouldShowToggle = titleOverflows || contentOverflows;
    final isExpanded = _isExpanded && shouldShowToggle;
    final showCollapsedContent = hasContent && remainingContentLines > 0;

    final collapsedTextSection = Column(
      key: const ValueKey<String>('fundraiser_collapsed_text'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hasTitle)
          Text(
            title,
            maxLines: _collapsedPreviewLines,
            overflow: TextOverflow.clip,
            style: titleStyle,
          ),
        if (showCollapsedContent) ...[
          if (hasTitle) Gap(AppConstants.gap6Px.h),
          LinkRichText(
            text: content,
            style: bodyStyle,
            theme: theme,
            maxLines: remainingContentLines,
          ),
        ],
      ],
    );
    final expandedTextSection = Column(
      key: const ValueKey<String>('fundraiser_expanded_text'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hasTitle) Text(title, style: titleStyle),
        if (hasContent) ...[
          if (hasTitle) Gap(AppConstants.gap6Px.h),
          LinkRichText(
            text: content,
            style: bodyStyle,
            theme: theme,
          ),
        ],
      ],
    );

    return SizedBox(
      width: contentWidth,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (shouldShowToggle)
            GestureDetector(
              onTap: _toggleExpansion,
              behavior: HitTestBehavior.opaque,
              child: AnimatedCrossFade(
                firstChild: collapsedTextSection,
                secondChild: expandedTextSection,
                crossFadeState: isExpanded
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst,
                duration: const Duration(milliseconds: 300),
                firstCurve: Curves.easeInOut,
                secondCurve: Curves.easeInOut,
                sizeCurve: Curves.easeInOut,
                alignment: Alignment.topLeft,
              ),
            )
          else
            collapsedTextSection,
          if (shouldShowToggle)
            GestureDetector(
              onTap: _toggleExpansion,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: EdgeInsets.only(top: AppConstants.gap4Px.h),
                child: TranslatedText(
                  isExpanded ? ViewConstants.seeLess : ViewConstants.seeMore,
                  style: bodyStyle.copyWith(
                    color: theme.primaryText,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildProofAndMetaRow(BaseTheme theme) {
    return Row(
      children: [
        _VetProofTile(
          proofReference: fundraiser.vetProofImage,
          onTap: _openVetProof,
        ),
        Gap(AppConstants.gap8Px.w),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.favorite_outline, color: theme.subText, size: 16.d),
              Gap(AppConstants.gap4Px.w),
              Flexible(
                child: Text(
                  '${fundraiser.donorCount} donors',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: theme.subText,
                    fontSize: AppConstants.font12Px.f,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  _TextLayoutMetrics _measureTextLayout({
    required String text,
    required TextStyle style,
    required double maxWidth,
    required int maxLines,
  }) {
    if (text.isEmpty) {
      return const _TextLayoutMetrics.empty();
    }

    if (maxLines <= 0) {
      return const _TextLayoutMetrics(
        lineCount: 0,
        didExceedMaxLines: true,
      );
    }

    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      maxLines: maxLines,
      textDirection: ui.TextDirection.ltr,
    );
    painter.layout(maxWidth: maxWidth);

    return _TextLayoutMetrics(
      lineCount: painter.computeLineMetrics().length,
      didExceedMaxLines: painter.didExceedMaxLines,
    );
  }
}

class _FundraiserMediaStrip extends StatelessWidget {
  const _FundraiserMediaStrip({required this.images});

  final List<String> images;

  @override
  Widget build(BuildContext context) {
    final horizontalPadding = AppConstants.gap16Px.w;
    final width = MediaQuery.sizeOf(context).width - (horizontalPadding * 2);

    if (images.length == 1) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
        child: FundraiserMediaImage(
          imageReference: images.first,
          width: width,
          height: 190.h,
          borderRadius: BorderRadius.circular(AppConstants.radius12Px),
        ),
      );
    }

    return SizedBox(
      height: 150.h,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
        itemCount: images.length,
        separatorBuilder: (context, index) => Gap(AppConstants.gap8Px.w),
        itemBuilder: (context, index) {
          return FundraiserMediaImage(
            imageReference: images[index],
            width: 190.w,
            height: 150.h,
            borderRadius: BorderRadius.circular(AppConstants.radius12Px),
          );
        },
      ),
    );
  }
}

class _OwnerInitialAvatar extends StatelessWidget {
  const _OwnerInitialAvatar({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().baseTheme;
    final trimmedName = name.trim();
    final initial = trimmedName.isEmpty ? '?' : trimmedName[0].toUpperCase();

    return Container(
      width: 38.d,
      height: 38.d,
      decoration: BoxDecoration(
        color: theme.background,
        shape: BoxShape.circle,
        border: Border.all(color: theme.dividerColor),
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          color: theme.primaryText,
          fontSize: AppConstants.font14Px.f,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _VetProofTile extends StatelessWidget {
  const _VetProofTile({
    required this.proofReference,
    required this.onTap,
  });

  final String proofReference;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().baseTheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppConstants.radiusMax),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: AppConstants.gap10Px.w,
            vertical: AppConstants.gap6Px.h,
          ),
          decoration: BoxDecoration(
            color: theme.background,
            borderRadius: BorderRadius.circular(AppConstants.radiusMax),
            border: Border.all(color: theme.dividerColor),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.assignment_outlined,
                color: theme.subText,
                size: 16.d,
              ),
              Gap(AppConstants.gap6Px.w),
              Text(
                'Vet Proof',
                style: TextStyle(
                  color: theme.primaryText,
                  fontSize: AppConstants.font12Px.f,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProgressSection extends StatelessWidget {
  const _ProgressSection({required this.fundraiser});

  final FundraiserModel fundraiser;

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().baseTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                _formatPkr(fundraiser.raisedAmount),
                style: TextStyle(
                  color: theme.primaryText,
                  fontSize: AppConstants.font18Px.f,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Text(
              'Goal ${_formatPkr(fundraiser.goalAmount)}',
              style: TextStyle(
                color: theme.subText,
                fontSize: AppConstants.font12Px.f,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        Gap(AppConstants.gap8Px.h),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppConstants.radiusMax),
          child: LinearProgressIndicator(
            value: fundraiser.progress,
            minHeight: 6.h,
            backgroundColor: theme.progressBarInactive,
            valueColor: AlwaysStoppedAnimation<Color>(theme.primary),
          ),
        ),
      ],
    );
  }
}

class _DonateButton extends StatelessWidget {
  const _DonateButton({
    required this.theme,
    required this.onTap,
  });

  final BaseTheme theme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(Icons.volunteer_activism_outlined, size: 19.d),
      label: const Text('Donate Now'),
      style: ElevatedButton.styleFrom(
        backgroundColor: theme.primary,
        foregroundColor: theme.onPrimary,
        padding: EdgeInsets.symmetric(vertical: AppConstants.gap12Px.h),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.radiusMax),
        ),
        elevation: 0,
        textStyle: TextStyle(
          fontSize: AppConstants.font14Px.f,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class FundraiserProofViewer extends StatelessWidget {
  const FundraiserProofViewer({
    super.key,
    required this.proofReference,
    required this.petName,
  });

  final String proofReference;
  final String petName;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 48.h,
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => AppRouter.pop(context),
                    icon: Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 26.d,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      '$petName Vet Proof',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: AppConstants.font16Px.f,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  SizedBox(width: 48.w),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: InteractiveViewer(
                  minScale: 1,
                  maxScale: 4,
                  child: FundraiserProofImage(
                    proofReference: proofReference,
                    fit: BoxFit.contain,
                    fullscreen: true,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FundraiserProofImage extends StatelessWidget {
  const FundraiserProofImage({
    super.key,
    required this.proofReference,
    this.fit = BoxFit.cover,
    this.fullscreen = false,
  });

  final String proofReference;
  final BoxFit fit;
  final bool fullscreen;

  bool get _isSolidPlaceholder => proofReference.startsWith('solid://');

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().baseTheme;
    final reference = proofReference.trim();

    if (reference.isEmpty || _isSolidPlaceholder) {
      return _buildPlaceholder(context, theme);
    }

    return FundraiserMediaImage(
      imageReference: reference,
      fit: fit,
      width: fullscreen ? MediaQuery.sizeOf(context).width : null,
      height: fullscreen ? MediaQuery.sizeOf(context).height * 0.6 : null,
      borderRadius: BorderRadius.zero,
    );
  }

  Widget _buildPlaceholder(BuildContext context, BaseTheme theme) {
    final backgroundColor = fullscreen ? const Color(0xFF1F2937) : theme.border;
    final iconColor = fullscreen ? Colors.white : theme.subText;

    return Container(
      width: fullscreen ? MediaQuery.sizeOf(context).width : double.infinity,
      height: fullscreen ? MediaQuery.sizeOf(context).height * 0.6 : null,
      color: backgroundColor,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.assignment_outlined,
              color: iconColor,
              size: fullscreen ? 58.d : 22.d,
            ),
            if (fullscreen) ...[
              Gap(AppConstants.gap12Px.h),
              Text(
                'Vet appointment proof',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: AppConstants.font16Px.f,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TextLayoutMetrics {
  final int lineCount;
  final bool didExceedMaxLines;

  const _TextLayoutMetrics({
    required this.lineCount,
    required this.didExceedMaxLines,
  });

  const _TextLayoutMetrics.empty()
      : lineCount = 0,
        didExceedMaxLines = false;
}

String _formatPostedDate(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final month = months[date.month - 1];
  return '$month ${date.day}, ${date.year}';
}

String _formatPkr(double amount) {
  final value = amount.round().toString();
  final buffer = StringBuffer();

  for (var i = 0; i < value.length; i += 1) {
    if (i > 0 && (value.length - i) % 3 == 0) {
      buffer.write(',');
    }
    buffer.write(value[i]);
  }

  return 'Rs. $buffer';
}
