import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/theme/base.dart';
import '../viewmodels/providers/theme_provider.dart';

class ProfileAvatar extends StatelessWidget {
  final String? url;
  final double size;
  final String? filePath;

  const ProfileAvatar({
    super.key,
    this.url,
    required this.size,
    this.filePath,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().baseTheme;

    if (filePath != null && filePath!.trim().isNotEmpty) {
      return ClipOval(
        child: Image.file(
          File(filePath!),
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) =>
              _buildNoProfileIcon(theme),
        ),
      );
    }

    if (url != null && url!.trim().isNotEmpty) {
      return ClipOval(
        child: CachedNetworkImage(
          imageUrl: url!,
          width: size,
          height: size,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.none,
          placeholder: (context, url) => _buildPlaceholder(theme),
          errorWidget: (context, url, error) => _buildNoProfileIcon(theme),
        ),
      );
    }

    return _buildNoProfileIcon(theme);
  }

  Widget _buildPlaceholder(BaseTheme theme) {
    return Container(
      width: size,
      height: size,
      color: theme.dividerColor,
    );
  }

  Widget _buildNoProfileIcon(BaseTheme theme) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: theme.dividerColor,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Icon(
          Icons.person_outline,
          size: size * 0.5,
          color: theme.subText,
        ),
      ),
    );
  }
}
