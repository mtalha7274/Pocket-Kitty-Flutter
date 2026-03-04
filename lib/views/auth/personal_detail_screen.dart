import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../config/theme/base.dart';
import '../../config/router/app_router.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/view_constants.dart';
import '../../core/extensions/double.dart';
import '../../core/extensions/int.dart';
import '../../core/resources/data_state.dart';
import '../../core/utils/ui_utils.dart';
import '../../viewmodels/auth_view_model.dart';
import '../../viewmodels/providers/theme_provider.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_field.dart';
import '../../widgets/translated_text.dart';
import '../home.dart';
import '../mixins/image_editor.dart';
import '../mixins/image_picker.dart';

class PersonalDetailScreen extends StatefulWidget {
  final bool isEditMode;

  const PersonalDetailScreen({
    super.key,
    this.isEditMode = false,
  });

  @override
  State<PersonalDetailScreen> createState() => _PersonalDetailScreenState();
}

class _PersonalDetailScreenState extends State<PersonalDetailScreen>
    with ImagePickerMixin, ImageEditorMixin {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _bioController = TextEditingController();
  String? _selectedPhotoPath;
  String? _initialPhotoUrl;
  bool _isSubmitting = false;
  String? _nameError;

  bool get _isNameValid => _nameController.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    final appUser = context.read<AuthViewModel>().appUser;
    _nameController.text = appUser?.name ?? '';
    _bioController.text = appUser?.bio ?? '';
    _initialPhotoUrl = appUser?.photoUrl;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _pickProfilePhoto() async {
    await pickImageFromGallery(
      onImagePicked: (XFile image) async {
        final compressedImage = await compressImage(File(image.path));
        if (!mounted) return;
        setState(() {
          _selectedPhotoPath = compressedImage.path;
        });
      },
    );
  }

  Future<void> _continue(AuthViewModel authViewModel) async {
    FocusScope.of(context).unfocus();

    if (!_isNameValid) {
      setState(() {
        _nameError = ViewConstants.nameCannotBeEmpty.tr();
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _nameError = null;
    });

    final result = await authViewModel.completePersonalDetails(
      name: _nameController.text,
      bio: _bioController.text,
      photoPath: _selectedPhotoPath,
    );

    if (!mounted) return;

    setState(() {
      _isSubmitting = false;
    });

    if (result is DataSuccess) {
      if (widget.isEditMode) {
        AppRouter.pop(context, true);
      } else {
        AppRouter.pushAndRemoveUntil(
          context,
          const Home(),
          predicate: (route) => false,
        );
      }
      return;
    }

    if (result is DataFailed) {
      showToast(result.error ?? ViewConstants.somethingWentWrong);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().baseTheme;
    final authViewModel = context.read<AuthViewModel>();
    final initials = _resolveInitials(_nameController.text);

    return Scaffold(
      backgroundColor: theme.background,
      body: SafeArea(
        child: Column(
          children: [
            CustomAppBar(
              title: ViewConstants.personalDetails,
              leftIcon: widget.isEditMode ? null : const SizedBox.shrink(),
              rightAction: const SizedBox.shrink(),
              onLeftTap: widget.isEditMode ? null : () {},
              showBottomBorder: false,
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  vertical: AppConstants.gap24Px.h,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _buildAvatar(theme, initials),
                    Gap(AppConstants.gap24Px.h),
                    TranslatedText(
                      ViewConstants.makeProfileFeelLikeYou,
                      style: TextStyle(
                        fontSize: AppConstants.font24Px.f,
                        fontWeight: FontWeight.w800,
                        color: theme.primaryText,
                        letterSpacing: -0.5,
                      ),
                    ),
                    Gap(AppConstants.gap8Px.h),
                    Padding(
                      padding: EdgeInsets.symmetric(
                          horizontal: AppConstants.gap32Px.w),
                      child: TranslatedText(
                        ViewConstants.personalDetailSubtitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: AppConstants.font14Px.f,
                          color: theme.subText,
                          height: 1.5,
                        ),
                      ),
                    ),
                    Gap(40.h),
                    Padding(
                      padding: EdgeInsets.symmetric(
                          horizontal: AppConstants.gap24Px.w),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildInputField(
                            theme: theme,
                            label: ViewConstants.name,
                            child: CustomField(
                              controller: _nameController,
                              hintText: ViewConstants.enterYourFullName,
                              theme: theme,
                              textCapitalization: TextCapitalization.words,
                              errorText: _nameError,
                              onChanged: (_) {
                                if (_nameError != null && _isNameValid) {
                                  setState(() => _nameError = null);
                                } else {
                                  setState(() {});
                                }
                              },
                            ),
                          ),
                          Gap(AppConstants.gap24Px.h),
                          _buildInputField(
                            theme: theme,
                            label: ViewConstants.bio,
                            child: CustomField(
                              controller: _bioController,
                              hintText: ViewConstants.tellPeopleAboutYou,
                              theme: theme,
                              minLines: 3,
                              maxLines: 5,
                              maxLength: 160,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Gap(AppConstants.gap16Px.h),
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                AppConstants.gap24Px.w,
                AppConstants.gap10Px.h,
                AppConstants.gap24Px.w,
                AppConstants.gap16Px.h,
              ),
              child: CustomButton(
                text: widget.isEditMode
                    ? ViewConstants.update
                    : ViewConstants.continueButton,
                isLoading: _isSubmitting,
                onPressed: (!_isNameValid || _isSubmitting)
                    ? null
                    : () => _continue(authViewModel),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputField({
    required BaseTheme theme,
    required String label,
    required Widget child,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(left: AppConstants.gap4Px.w),
          child: TranslatedText(
            label,
            style: TextStyle(
              color: theme.primaryText,
              fontWeight: FontWeight.w600,
              fontSize: AppConstants.font14Px.f,
            ),
          ),
        ),
        Gap(AppConstants.gap8Px.h),
        child,
      ],
    );
  }

  Widget _buildAvatar(BaseTheme theme, String initials) {
    final hasRemotePhoto =
        _initialPhotoUrl != null && _initialPhotoUrl!.trim().isNotEmpty;

    Widget avatarContent;
    if (_selectedPhotoPath != null) {
      avatarContent = Image.file(
        File(_selectedPhotoPath!),
        fit: BoxFit.cover,
      );
    } else if (hasRemotePhoto) {
      avatarContent = CachedNetworkImage(
        imageUrl: _initialPhotoUrl!,
        fit: BoxFit.cover,
        placeholder: (context, url) => Container(
          color: theme.inputBackground,
          alignment: Alignment.center,
          child: SizedBox(
            width: 24.d,
            height: 24.d,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: theme.primary,
            ),
          ),
        ),
        errorWidget: (context, url, error) =>
            _buildInitialsAvatar(theme, initials),
      );
    } else {
      avatarContent = _buildInitialsAvatar(theme, initials);
    }

    return GestureDetector(
      onTap: _pickProfilePhoto,
      child: Stack(
        alignment: Alignment.bottomRight,
        children: [
          Container(
            width: 120.d,
            height: 120.d,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: theme.inputBackground,
              border: Border.all(
                color: theme.primary.withAlpha(20),
                width: 4,
              ),
            ),
            child: ClipOval(child: avatarContent),
          ),
          Container(
            padding: EdgeInsets.all(AppConstants.gap8Px.w),
            decoration: BoxDecoration(
              color: theme.primary,
              shape: BoxShape.circle,
              border: Border.all(
                color: theme.background,
                width: 3,
              ),
            ),
            child: Icon(
              Icons.camera_alt_rounded,
              color: Colors.white,
              size: 20.d,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInitialsAvatar(BaseTheme theme, String initials) {
    return Container(
      color: theme.primary.withAlpha(20),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: TextStyle(
          color: theme.primary,
          fontSize: AppConstants.font32Px.f,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  String _resolveInitials(String name) {
    final parts = name
        .trim()
        .split(' ')
        .where((value) => value.isNotEmpty)
        .take(2)
        .toList();

    if (parts.isEmpty) return 'U';
    return parts.map((part) => part[0].toUpperCase()).join();
  }
}
