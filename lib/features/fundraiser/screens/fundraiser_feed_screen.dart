import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/router/app_router.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/view_constants.dart';
import '../../../core/extensions/double.dart';
import '../../../core/extensions/int.dart';
import '../../../core/resources/data_state.dart';
import '../../../viewmodels/providers/theme_provider.dart';
import '../../../views/community/report_content_screen.dart';
import '../data/dummy_fundraisers.dart';
import '../models/fundraiser_model.dart';
import '../widgets/fundraiser_card.dart';

class FundraiserFeedScreen extends StatefulWidget {
  const FundraiserFeedScreen({
    super.key,
    this.fundraisers,
  });

  final List<FundraiserModel>? fundraisers;

  @override
  State<FundraiserFeedScreen> createState() => _FundraiserFeedScreenState();
}

class _FundraiserFeedScreenState extends State<FundraiserFeedScreen> {
  late List<FundraiserModel> _fundraisers;

  @override
  void initState() {
    super.initState();
    _fundraisers = List<FundraiserModel>.of(
      widget.fundraisers ?? dummyFundraisers,
    );
  }

  @override
  void didUpdateWidget(covariant FundraiserFeedScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.fundraisers != widget.fundraisers) {
      _fundraisers = List<FundraiserModel>.of(
        widget.fundraisers ?? dummyFundraisers,
      );
    }
  }

  void _hideFundraiser(FundraiserModel fundraiser) {
    setState(() {
      _fundraisers.removeWhere((item) => item.id == fundraiser.id);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Fundraiser hidden'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _reportFundraiser(FundraiserModel fundraiser) async {
    await AppRouter.push(
      context,
      ReportContentScreen(
        title: ViewConstants.reportFundraiser,
        prompt: ViewConstants.reportFundraiserPrompt,
        successTitle: ViewConstants.fundraiserReported,
        onSubmit: (reason, description) async {
          return const DataSuccess<void>(null);
        },
      ),
    );
  }

  void _blockOwner(FundraiserModel fundraiser) {
    setState(() {
      _fundraisers.removeWhere(
        (item) => item.postedBy == fundraiser.postedBy,
      );
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Owner blocked'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().baseTheme;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;

    if (_fundraisers.isEmpty) {
      return ListView(
        key: const PageStorageKey<String>('fundraiser_feed_empty'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.only(bottom: bottomPadding + 88.0.h),
        children: [
          SizedBox(height: 120.h),
          Icon(
            Icons.volunteer_activism_outlined,
            color: theme.subText,
            size: 42.d,
          ),
          SizedBox(height: AppConstants.gap12Px.h),
          Text(
            'No fundraisers to show',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: theme.subText,
              fontSize: AppConstants.font14Px.f,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      key: const PageStorageKey<String>('fundraiser_feed_list'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.only(bottom: bottomPadding + 88.0.h),
      itemCount: _fundraisers.length,
      separatorBuilder: (context, index) => Divider(
        height: 1,
        thickness: 1,
        color: theme.dividerColor,
      ),
      itemBuilder: (context, index) {
        final fundraiser = _fundraisers[index];
        return FundraiserCard(
          fundraiser: fundraiser,
          onHide: () => _hideFundraiser(fundraiser),
          onReport: () => _reportFundraiser(fundraiser),
          onBlockOwner: () => _blockOwner(fundraiser),
        );
      },
    );
  }
}
