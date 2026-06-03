import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme/base.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/extensions/int.dart';
import '../../../viewmodels/providers/theme_provider.dart';

class FundraiserMediaImage extends StatelessWidget {
  const FundraiserMediaImage({
    super.key,
    required this.imageReference,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.borderRadius,
  });

  final String? imageReference;
  final BoxFit fit;
  final double? width;
  final double? height;
  final BorderRadiusGeometry? borderRadius;

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().baseTheme;
    final reference = imageReference?.trim();
    final radius =
        borderRadius ?? BorderRadius.circular(AppConstants.radius12Px);

    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(
        width: width,
        height: height,
        child: _buildImage(reference, theme),
      ),
    );
  }

  Widget _buildImage(String? reference, BaseTheme theme) {
    if (reference == null || reference.isEmpty) {
      return _buildPlaceholder(theme);
    }

    if (reference.startsWith('http://') || reference.startsWith('https://')) {
      return Image.network(
        reference,
        fit: fit,
        width: width,
        height: height,
        errorBuilder: (context, error, stackTrace) => _buildPlaceholder(theme),
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return _buildPlaceholder(theme);
        },
      );
    }

    final assetPath = reference.startsWith('asset://')
        ? reference.replaceFirst('asset://', '')
        : reference;

    if (assetPath.startsWith('assets/')) {
      return Image.asset(
        assetPath,
        fit: fit,
        width: width,
        height: height,
        errorBuilder: (context, error, stackTrace) => _buildPlaceholder(theme),
      );
    }

    final file = File(reference);
    if (file.existsSync()) {
      return Image.file(
        file,
        fit: fit,
        width: width,
        height: height,
        errorBuilder: (context, error, stackTrace) => _buildPlaceholder(theme),
      );
    }

    return _buildPlaceholder(theme);
  }

  Widget _buildPlaceholder(BaseTheme theme) {
    return Container(
      color: theme.dividerColor,
      alignment: Alignment.center,
      child: Icon(
        Icons.pets,
        color: theme.subText,
        size: 32.d,
      ),
    );
  }
}
