import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:pet_assistant/widgets/custom_drag_handle.dart';
import 'package:provider/provider.dart';
import '../../config/router/app_router.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/view_constants.dart';
import '../../core/extensions/double.dart';
import '../../core/extensions/int.dart';
import '../../viewmodels/providers/theme_provider.dart';
import '../../widgets/popups/native_popup.dart';
import '../../widgets/translated_text.dart';

class NotificationOptionSheet extends StatelessWidget {
  final VoidCallback onDelete;

  const NotificationOptionSheet({
    super.key,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.read<ThemeProvider>().baseTheme;
    return Container(
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(AppConstants.radius24Px),
          topRight: Radius.circular(AppConstants.radius24Px),
        ),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CustomDragHandle(),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: AppConstants.gap8Px.w),
              child: _buildDeleteOption(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeleteOption(BuildContext context) {
    return InkWell(
      onTap: () {
        AppRouter.pop(context);
        showNativePopup(
          context,
          title: ViewConstants.deleteNotification,
          description: ViewConstants.deleteNotificationDescription,
          secondaryActionTitle: ViewConstants.cancel,
          primaryActionTitle: ViewConstants.delete,
          secondaryAction: () => AppRouter.pop(context),
          primaryAction: () {
            onDelete();
            AppRouter.pop(context);
          },
        );
      },
      borderRadius: BorderRadius.circular(AppConstants.radius16Px),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: AppConstants.gap16Px.w,
          vertical: AppConstants.gap16Px.h,
        ),
        child: Row(
          children: [
            Container(
              width: 40.w,
              height: 40.h,
              decoration: BoxDecoration(
                color: Colors.red.withAlpha(26),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.delete_outline,
                color: Colors.red,
                size: 20.d,
              ),
            ),
            Gap(AppConstants.gap16Px.w),
            Expanded(
              child: TranslatedText(
                ViewConstants.delete,
                style: TextStyle(
                  fontSize: AppConstants.font14Px.f,
                  fontWeight: FontWeight.w600,
                  color: Colors.red,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
