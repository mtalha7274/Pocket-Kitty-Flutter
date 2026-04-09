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
import '../../core/utils/enums.dart';
import '../../core/utils/ui_utils.dart';
import '../../viewmodels/providers/theme_provider.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_field.dart';
import '../../widgets/translated_text.dart';
import 'report_success_screen.dart';

class ReportContentScreen extends StatefulWidget {
  final String title;
  final String prompt;
  final String successTitle;
  final Future<DataState<void>> Function(
    ReportReason reason,
    String? description,
  ) onSubmit;

  const ReportContentScreen({
    super.key,
    required this.title,
    required this.prompt,
    required this.successTitle,
    required this.onSubmit,
  });

  @override
  State<ReportContentScreen> createState() => _ReportContentScreenState();
}

class _ReportContentScreenState extends State<ReportContentScreen> {
  final TextEditingController _descriptionController = TextEditingController();
  ReportReason? _selectedReason = ReportReason.spam;
  bool _isSubmitting = false;

  bool get _showsDescriptionField =>
      _selectedReason?.requiresDescription ?? false;

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final selectedReason = _selectedReason;
    if (selectedReason == null) {
      showToast(ViewConstants.reportReasonRequired);
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    final description =
        _showsDescriptionField ? _descriptionController.text.trim() : '';
    final result = await widget.onSubmit(
      selectedReason,
      description.isEmpty ? null : description,
    );

    if (!mounted) return;

    setState(() {
      _isSubmitting = false;
    });

    if (result is DataSuccess) {
      await AppRouter.pushReplacement(
        context,
        ReportSuccessScreen(
          title: widget.successTitle,
        ),
      );
      return;
    }

    showToast(result.error ?? ViewConstants.somethingWentWrong);
  }

  void _onReasonSelected(ReportReason reason) {
    setState(() {
      _selectedReason = reason;
      if (!reason.requiresDescription) {
        _descriptionController.clear();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.read<ThemeProvider>().baseTheme;

    return Scaffold(
      backgroundColor: theme.surface,
      body: SafeArea(
        child: Column(
          children: [
            CustomAppBar(
              title: widget.title,
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(AppConstants.gap16Px.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ViewConstants.helpUsKeepAppSafe.tr(
                        args: [ViewConstants.appTitle.tr()],
                      ),
                      style: TextStyle(
                        fontSize: AppConstants.font24Px.f,
                        fontWeight: FontWeight.w800,
                        color: theme.primaryText,
                        height: 1.2,
                      ),
                    ),
                    Gap(AppConstants.gap12Px.h),
                    TranslatedText(
                      widget.prompt,
                      style: TextStyle(
                        fontSize: AppConstants.font14Px.f,
                        color: theme.subText,
                        height: 1.5,
                      ),
                    ),
                    Gap(AppConstants.gap24Px.h),
                    for (final reason in ReportReason.values) ...[
                      _buildReasonTile(theme, reason),
                      Gap(AppConstants.gap10Px.h),
                    ],
                    if (_showsDescriptionField) ...[
                      Gap(AppConstants.gap8Px.h),
                      TranslatedText(
                        ViewConstants.reportDetailsOptional,
                        style: TextStyle(
                          fontSize: AppConstants.font14Px.f,
                          fontWeight: FontWeight.w600,
                          color: theme.primaryText,
                        ),
                      ),
                      Gap(AppConstants.gap8Px.h),
                      CustomField(
                        variant: CustomFieldVariant.outlined,
                        controller: _descriptionController,
                        theme: theme,
                        hintText: ViewConstants.reportDetailsHint,
                        maxLines: 4,
                        minLines: 3,
                        textInputType: TextInputType.multiline,
                        textCapitalization: TextCapitalization.sentences,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                AppConstants.gap16Px.w,
                AppConstants.gap8Px.h,
                AppConstants.gap16Px.w,
                AppConstants.gap16Px.h,
              ),
              child: CustomButton(
                text: ViewConstants.submitReport,
                onPressed: _submit,
                isLoading: _isSubmitting,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReasonTile(BaseTheme theme, ReportReason reason) {
    final isSelected = reason == _selectedReason;

    return InkWell(
      onTap: () => _onReasonSelected(reason),
      borderRadius: BorderRadius.circular(AppConstants.radius16Px),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: EdgeInsets.symmetric(
          horizontal: AppConstants.gap16Px.w,
          vertical: AppConstants.gap16Px.h,
        ),
        decoration: BoxDecoration(
          color:
              isSelected ? theme.primary.withAlpha(14) : theme.inputBackground,
          borderRadius: BorderRadius.circular(AppConstants.radius16Px),
        ),
        child: Row(
          children: [
            Icon(
              isSelected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_off_outlined,
              color: isSelected ? theme.primary : theme.subText,
              size: 20.d,
            ),
            Gap(AppConstants.gap12Px.w),
            Expanded(
              child: TranslatedText(
                reason.labelKey,
                style: TextStyle(
                  fontSize: AppConstants.font14Px.f,
                  fontWeight: FontWeight.w600,
                  color: theme.primaryText,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
