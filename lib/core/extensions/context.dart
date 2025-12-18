import 'package:flutter/material.dart';
import 'package:pet_assistant/config/theme/base.dart';
import 'package:provider/provider.dart';

import '../../viewmodels/theme_provider.dart';

extension ContextExtension on BuildContext {
  BaseTheme get theme => read<ThemeProvider>().baseTheme;
}
