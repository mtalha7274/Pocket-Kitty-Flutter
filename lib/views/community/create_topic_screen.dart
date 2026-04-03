import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:pet_assistant/config/router/app_router.dart';
import 'package:pet_assistant/config/theme/base.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/core/constants/view_constants.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import 'package:pet_assistant/core/extensions/int.dart';
import 'package:pet_assistant/core/resources/data_state.dart';
import 'package:pet_assistant/core/utils/topic_slug_utils.dart';
import 'package:pet_assistant/core/utils/ui_utils.dart';
import 'package:pet_assistant/viewmodels/auth_view_model.dart';
import 'package:pet_assistant/viewmodels/providers/theme_provider.dart';
import 'package:pet_assistant/viewmodels/topics_view_model.dart';
import 'package:pet_assistant/widgets/custom_app_bar.dart';
import 'package:pet_assistant/widgets/custom_button.dart';
import 'package:pet_assistant/widgets/custom_field.dart';
import 'package:pet_assistant/views/mixins/search_debounce_mixin.dart';
import 'package:provider/provider.dart';

class CreateTopicScreen extends StatefulWidget {
  const CreateTopicScreen({super.key});

  @override
  State<CreateTopicScreen> createState() => _CreateTopicScreenState();
}

class _CreateTopicScreenState extends State<CreateTopicScreen>
    with SearchDebounceMixin {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  late final TopicsViewModel _viewModel;
  var _didBindViewModel = false;

  int _nameAvailabilityTicket = 0;
  bool _nameAvailabilityChecking = false;
  bool _nameAvailabilityVerified = false;

  @override
  void initState() {
    super.initState();
    _nameController.addListener(_onNameChanged);
    _descriptionController.addListener(_onNameOrDescriptionChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didBindViewModel) return;
    _didBindViewModel = true;
    _viewModel = TopicsViewModel(
      authViewModel: context.read<AuthViewModel>(),
    );
  }

  void _resetNameAvailabilityUi() {
    cancelSearchDebounce();
    _nameAvailabilityTicket++;
    _nameAvailabilityChecking = false;
    _nameAvailabilityVerified = false;
  }

  void _onNameChanged() {
    _onNameOrDescriptionChanged();

    final name = _nameController.text.trim();
    if (name.isEmpty) {
      _resetNameAvailabilityUi();
      setState(() {});
      return;
    }

    if (name.length > AppConstants.topicNameMaxLength) {
      _resetNameAvailabilityUi();
      _viewModel.createNameError = ViewConstants.topicNameTooLong.tr();
      setState(() {});
      return;
    }

    final slug = topicSlugFromDisplayName(name);
    if (slug.isEmpty) {
      _resetNameAvailabilityUi();
      _viewModel.createNameError = ViewConstants.topicNameInvalidSlug.tr();
      setState(() {});
      return;
    }

    if (_viewModel.createNameError == ViewConstants.topicAlreadyExists.tr()) {
      _viewModel.createNameError = null;
    }

    _nameAvailabilityVerified = false;
    _nameAvailabilityChecking = true;
    setState(() {});

    scheduleSearchDebounce(_runDebouncedNameAvailabilityCheck);
  }

  void _onNameOrDescriptionChanged() {
    if (_viewModel.createNameError != null ||
        _viewModel.createDescriptionError != null) {
      _viewModel.clearCreateFieldErrors();
      setState(() {});
    }
  }

  Future<void> _runDebouncedNameAvailabilityCheck() async {
    final ticket = ++_nameAvailabilityTicket;
    final name = _nameController.text.trim();

    if (name.isEmpty) {
      if (!mounted || ticket != _nameAvailabilityTicket) return;
      setState(() {
        _nameAvailabilityChecking = false;
        _nameAvailabilityVerified = false;
      });
      return;
    }

    if (name.length > AppConstants.topicNameMaxLength) {
      if (!mounted || ticket != _nameAvailabilityTicket) return;
      setState(() {
        _nameAvailabilityChecking = false;
        _nameAvailabilityVerified = false;
        _viewModel.createNameError = ViewConstants.topicNameTooLong.tr();
      });
      return;
    }

    final slug = topicSlugFromDisplayName(name);
    if (slug.isEmpty) {
      if (!mounted || ticket != _nameAvailabilityTicket) return;
      setState(() {
        _nameAvailabilityChecking = false;
        _nameAvailabilityVerified = false;
        _viewModel.createNameError = ViewConstants.topicNameInvalidSlug.tr();
      });
      return;
    }

    final result = await _viewModel.topicExistsBySlug(slug);

    if (!mounted || ticket != _nameAvailabilityTicket) return;

    setState(() {
      _nameAvailabilityChecking = false;
    });

    if (result is DataSuccess<bool> && result.data != null) {
      if (result.data!) {
        setState(() {
          _viewModel.createNameError = ViewConstants.topicAlreadyExists.tr();
          _nameAvailabilityVerified = false;
        });
      } else {
        setState(() {
          _viewModel.createNameError = null;
          _nameAvailabilityVerified = true;
        });
      }
      return;
    }

    if (result is DataFailed<bool>) {
      if (!mounted || ticket != _nameAvailabilityTicket) return;
      setState(() {
        _nameAvailabilityVerified = false;
      });
      showToast(result.error ?? ViewConstants.somethingWentWrong.tr());
    }
  }

  Widget? _nameSearchStatusSuffix(BaseTheme theme) {
    if (_nameController.text.trim().isEmpty) return null;
    if (_nameAvailabilityChecking) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: AppConstants.gap12Px.w),
        child: SizedBox(
          width: 14.d,
          height: 14.d,
          child: CircularProgressIndicator(
            strokeWidth: 1.5,
            valueColor: AlwaysStoppedAnimation<Color>(theme.primary),
          ),
        ),
      );
    }
    if (_nameAvailabilityVerified) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: AppConstants.gap12Px.w),
        child: Icon(
          Icons.check_circle_rounded,
          color: theme.primary,
          size: 18.d,
        ),
      );
    }
    return null;
  }

  @override
  void dispose() {
    disposeSearchDebounce();
    _nameController.removeListener(_onNameChanged);
    _descriptionController.removeListener(_onNameOrDescriptionChanged);
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submitCreate() async {
    FocusScope.of(context).unfocus();

    void notify() {
      if (mounted) setState(() {});
    }

    final created = await _viewModel.createTopicSubmit(
      nameRaw: _nameController.text,
      descriptionRaw: _descriptionController.text,
      onToast: showToast,
      onBusyChanged: notify,
    );

    if (!mounted) return;

    if (created != null) {
      AppRouter.pop(context, created);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.read<ThemeProvider>().baseTheme;

    return Scaffold(
      backgroundColor: theme.surface,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CustomAppBar(
              title: ViewConstants.createNewTopicSection,
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.only(
                  left: AppConstants.gap16Px.w,
                  right: AppConstants.gap16Px.w,
                  top: AppConstants.gap16Px.h,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CustomField(
                      variant: CustomFieldVariant.search,
                      controller: _nameController,
                      theme: theme,
                      hintText: ViewConstants.topicNameHint,
                      maxLength: AppConstants.topicNameMaxLength,
                      errorText: _viewModel.createNameError,
                      textCapitalization: TextCapitalization.sentences,
                      searchStatusSuffix: _nameSearchStatusSuffix(theme),
                      showSearchClearButton: false,
                    ),
                    Gap(AppConstants.gap12Px.h),
                    CustomField(
                      variant: CustomFieldVariant.outlined,
                      controller: _descriptionController,
                      theme: theme,
                      hintText: ViewConstants.topicDescriptionHint,
                      maxLines: 6,
                      minLines: 3,
                      maxLength: AppConstants.topicDescriptionMaxLength,
                      errorText: _viewModel.createDescriptionError,
                      textInputType: TextInputType.multiline,
                      textCapitalization: TextCapitalization.sentences,
                    ),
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
                text: ViewConstants.createTopicAction,
                onPressed: _submitCreate,
                isLoading: _viewModel.isSubmittingCreate,
                enabled: _nameAvailabilityVerified,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
