import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gap/gap.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../config/router/app_router.dart';
import '../../../config/theme/base.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/view_constants.dart';
import '../../../core/extensions/double.dart';
import '../../../core/extensions/int.dart';
import '../../../viewmodels/providers/theme_provider.dart';
import '../../../widgets/custom_app_bar.dart';

class CreateFundraiserScreen extends StatefulWidget {
  const CreateFundraiserScreen({super.key});

  @override
  State<CreateFundraiserScreen> createState() => _CreateFundraiserScreenState();
}

class _CreateFundraiserScreenState extends State<CreateFundraiserScreen> {
  final _formKey = GlobalKey<FormState>();
  final _imagePicker = ImagePicker();
  final _titleController = TextEditingController();
  final _petNameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _amountController = TextEditingController();
  final _bankNameController = TextEditingController();
  final _accountTitleController = TextEditingController();
  final _accountNumberController = TextEditingController();
  final List<XFile> _petImages = [];

  XFile? _vetProofImage;
  bool _attemptedSubmit = false;

  @override
  void dispose() {
    _titleController.dispose();
    _petNameController.dispose();
    _descriptionController.dispose();
    _amountController.dispose();
    _bankNameController.dispose();
    _accountTitleController.dispose();
    _accountNumberController.dispose();
    super.dispose();
  }

  Future<void> _pickPetImages() async {
    final remainingSlots = 5 - _petImages.length;
    if (remainingSlots <= 0) return;

    try {
      final images = await _imagePicker.pickMultiImage();
      if (images.isEmpty || !mounted) return;

      setState(() {
        _petImages.addAll(images.take(remainingSlots));
      });

      if (images.length > remainingSlots && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('You can add up to 5 pet images.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to pick images right now.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _pickVetProofImage() async {
    try {
      final image = await _imagePicker.pickImage(source: ImageSource.gallery);
      if (image == null || !mounted) return;

      setState(() {
        _vetProofImage = image;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to pick proof image right now.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _submit() {
    setState(() {
      _attemptedSubmit = true;
    });

    final isFormValid = _formKey.currentState?.validate() ?? false;
    final hasRequiredImages = _petImages.isNotEmpty && _vetProofImage != null;
    if (!isFormValid || !hasRequiredImages) return;

    AppRouter.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().baseTheme;

    return Scaffold(
      backgroundColor: theme.surface,
      body: SafeArea(
        child: Column(
          children: [
            CustomAppBar(
              title: ViewConstants.createFundraiser,
              leftIcon: Icon(
                Icons.close,
                size: 26.d,
                color: theme.subText,
              ),
              onLeftTap: () => AppRouter.pop(context),
            ),
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => FocusScope.of(context).unfocus(),
                child: Form(
                  key: _formKey,
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      AppConstants.gap20Px.w,
                      AppConstants.gap20Px.h,
                      AppConstants.gap20Px.w,
                      AppConstants.gap24Px.h,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildTextField(
                          theme: theme,
                          controller: _titleController,
                          label: 'Fundraiser Title',
                          textCapitalization: TextCapitalization.sentences,
                          validator: _requiredValidator(
                              'Fundraiser title is required'),
                        ),
                        Gap(AppConstants.gap16Px.h),
                        _buildTextField(
                          theme: theme,
                          controller: _petNameController,
                          label: 'Pet Name',
                          validator: _requiredValidator('Pet name is required'),
                        ),
                        Gap(AppConstants.gap16Px.h),
                        _buildTextField(
                          theme: theme,
                          controller: _descriptionController,
                          label: "What happened & what's needed",
                          maxLines: 5,
                          textCapitalization: TextCapitalization.sentences,
                          validator: (value) {
                            final text = value?.trim() ?? '';
                            if (text.isEmpty) {
                              return 'Description is required';
                            }
                            if (text.length < 20) {
                              return 'Please enter at least 20 characters';
                            }
                            return null;
                          },
                        ),
                        Gap(AppConstants.gap16Px.h),
                        _buildTextField(
                          theme: theme,
                          controller: _amountController,
                          label: 'Amount Needed',
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[0-9.]'),
                            ),
                          ],
                          validator: (value) {
                            final amount = double.tryParse(value?.trim() ?? '');
                            if (amount == null) {
                              return 'Amount is required';
                            }
                            if (amount <= 0) {
                              return 'Amount must be greater than 0';
                            }
                            return null;
                          },
                        ),
                        Gap(AppConstants.gap20Px.h),
                        _buildPetImagesPicker(theme),
                        Gap(AppConstants.gap20Px.h),
                        _buildVetProofPicker(theme),
                        Gap(AppConstants.gap20Px.h),
                        _buildTextField(
                          theme: theme,
                          controller: _bankNameController,
                          label: 'Your Bank Name',
                          validator:
                              _requiredValidator('Bank name is required'),
                        ),
                        Gap(AppConstants.gap16Px.h),
                        _buildTextField(
                          theme: theme,
                          controller: _accountTitleController,
                          label: 'Account Title',
                          validator: _requiredValidator(
                            'Account title is required',
                          ),
                        ),
                        Gap(AppConstants.gap16Px.h),
                        _buildTextField(
                          theme: theme,
                          controller: _accountNumberController,
                          label: 'Account Number',
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          validator: _requiredValidator(
                            'Account number is required',
                          ),
                        ),
                        Gap(AppConstants.gap24Px.h),
                        ElevatedButton(
                          onPressed: _submit,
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
                            'Post Fundraiser',
                            style: TextStyle(
                              fontSize: AppConstants.font16Px.f,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  FormFieldValidator<String> _requiredValidator(String message) {
    return (value) {
      if ((value ?? '').trim().isEmpty) {
        return message;
      }
      return null;
    };
  }

  Widget _buildTextField({
    required BaseTheme theme,
    required TextEditingController controller,
    required String label,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    FormFieldValidator<String>? validator,
    TextCapitalization textCapitalization = TextCapitalization.words,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      validator: validator,
      maxLines: maxLines,
      textCapitalization: textCapitalization,
      style: TextStyle(
        color: theme.primaryText,
        fontSize: AppConstants.font16Px.f,
      ),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(
          color: theme.subText,
          fontSize: AppConstants.font14Px.f,
          fontWeight: FontWeight.w600,
        ),
        filled: true,
        fillColor: theme.background,
        contentPadding: EdgeInsets.symmetric(
          horizontal: AppConstants.gap14Px.w,
          vertical: AppConstants.gap14Px.h,
        ),
        border: _inputBorder(theme.dividerColor),
        enabledBorder: _inputBorder(theme.dividerColor),
        focusedBorder: _inputBorder(theme.primary),
        errorBorder: _inputBorder(theme.critical),
        focusedErrorBorder: _inputBorder(theme.critical),
      ),
    );
  }

  OutlineInputBorder _inputBorder(Color color) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppConstants.radius12Px),
      borderSide: BorderSide(color: color),
    );
  }

  Widget _buildPetImagesPicker(BaseTheme theme) {
    final showError = _attemptedSubmit && _petImages.isEmpty;
    final canAddMore = _petImages.length < 5;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionLabel(text: 'Pet Images', theme: theme),
        Gap(AppConstants.gap8Px.h),
        if (_petImages.isNotEmpty) ...[
          Wrap(
            spacing: AppConstants.gap8Px.w,
            runSpacing: AppConstants.gap8Px.h,
            children: [
              for (var index = 0; index < _petImages.length; index += 1)
                _PickedImageTile(
                  image: _petImages[index],
                  theme: theme,
                  onRemove: () {
                    setState(() {
                      _petImages.removeAt(index);
                    });
                  },
                ),
            ],
          ),
          Gap(AppConstants.gap10Px.h),
        ],
        OutlinedButton.icon(
          onPressed: canAddMore ? _pickPetImages : null,
          icon: Icon(Icons.add_photo_alternate_outlined, size: 20.d),
          label: Text(
            _petImages.isEmpty
                ? 'Add pet images'
                : 'Add more (${_petImages.length}/5)',
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: canAddMore ? theme.primary : theme.subText,
            side: BorderSide(
              color: showError ? theme.critical : theme.border,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppConstants.radiusMax),
            ),
            padding: EdgeInsets.symmetric(
              horizontal: AppConstants.gap16Px.w,
              vertical: AppConstants.gap12Px.h,
            ),
          ),
        ),
        if (showError)
          _ValidationText(theme: theme, text: 'Add at least one pet image'),
      ],
    );
  }

  Widget _buildVetProofPicker(BaseTheme theme) {
    final showError = _attemptedSubmit && _vetProofImage == null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionLabel(text: 'Vet Appointment Proof', theme: theme),
        Gap(AppConstants.gap8Px.h),
        if (_vetProofImage != null) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _PickedImageTile(
                image: _vetProofImage!,
                theme: theme,
                onRemove: () {
                  setState(() {
                    _vetProofImage = null;
                  });
                },
                size: 92.d,
              ),
              Gap(AppConstants.gap12Px.w),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickVetProofImage,
                  icon: Icon(Icons.swap_horiz, size: 20.d),
                  label: const Text('Replace proof'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.primary,
                    side: BorderSide(color: theme.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppConstants.radiusMax,
                      ),
                    ),
                    padding: EdgeInsets.symmetric(
                      vertical: AppConstants.gap12Px.h,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ] else
          OutlinedButton.icon(
            onPressed: _pickVetProofImage,
            icon: Icon(Icons.assignment_outlined, size: 20.d),
            label: const Text('Add vet proof'),
            style: OutlinedButton.styleFrom(
              foregroundColor: theme.primary,
              side: BorderSide(
                color: showError ? theme.critical : theme.border,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppConstants.radiusMax),
              ),
              padding: EdgeInsets.symmetric(
                horizontal: AppConstants.gap16Px.w,
                vertical: AppConstants.gap12Px.h,
              ),
            ),
          ),
        if (showError)
          _ValidationText(
            theme: theme,
            text: 'Vet appointment proof is required',
          ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({
    required this.text,
    required this.theme,
  });

  final String text;
  final BaseTheme theme;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: theme.primaryText,
        fontSize: AppConstants.font14Px.f,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

class _PickedImageTile extends StatelessWidget {
  const _PickedImageTile({
    required this.image,
    required this.theme,
    required this.onRemove,
    this.size,
  });

  final XFile image;
  final BaseTheme theme;
  final VoidCallback onRemove;
  final double? size;

  @override
  Widget build(BuildContext context) {
    final tileSize = size ?? 78.d;

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppConstants.radius12Px),
      child: SizedBox(
        width: tileSize,
        height: tileSize,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.file(
              File(image.path),
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                color: theme.dividerColor,
                child: Icon(Icons.image_not_supported, color: theme.subText),
              ),
            ),
            Positioned(
              top: 4.h,
              right: 4.w,
              child: GestureDetector(
                onTap: onRemove,
                child: Container(
                  padding: EdgeInsets.all(4.d),
                  decoration: BoxDecoration(
                    color: Colors.black.withAlpha(150),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.close,
                    color: Colors.white,
                    size: 16.d,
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

class _ValidationText extends StatelessWidget {
  const _ValidationText({
    required this.theme,
    required this.text,
  });

  final BaseTheme theme;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: AppConstants.gap6Px.h),
      child: Text(
        text,
        style: TextStyle(
          color: theme.critical,
          fontSize: AppConstants.font12Px.f,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
