import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../config/theme/base.dart';
import '../../core/utils/helpers.dart';

class LinkRichText extends StatelessWidget {
  final String text;
  final TextStyle style;
  final BaseTheme theme;
  final int? maxLines;
  final TextOverflow? overflow;

  const LinkRichText({
    super.key,
    required this.text,
    required this.style,
    required this.theme,
    this.maxLines,
    this.overflow,
  });

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) {
      return const SizedBox.shrink();
    }

    final spans = _buildTextSpans();

    if (spans.isEmpty) {
      return Text(
        text,
        style: style,
        maxLines: maxLines,
        overflow: overflow ?? TextOverflow.clip,
      );
    }

    return RichText(
      text: TextSpan(children: spans),
      maxLines: maxLines,
      overflow: overflow ?? TextOverflow.clip,
    );
  }

  List<InlineSpan> _buildTextSpans() {
    final spans = <InlineSpan>[];

    final regex = RegExp(
        r'([a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,})|'
        r'((?:https?:\/\/)?(?:www\.)?[-a-zA-Z0-9@:%._\+~#=]{1,256}\.[a-zA-Z0-9()]{1,6}\b(?:[-a-zA-Z0-9()@:%_\+.~#?&//=]*))|' // URL
        r'(\+?[\d\s-]{8,20})',
        caseSensitive: false);

    int lastMatchEnd = 0;

    for (final match in regex.allMatches(text)) {
      if (match.start > lastMatchEnd) {
        spans.add(TextSpan(
          text: text.substring(lastMatchEnd, match.start),
          style: style,
        ));
      }

      final matchedText = match.group(0)!;
      final isEmail = match.group(1) != null;
      final isUrl = match.group(2) != null && match.group(1) == null;
      final isPhone = match.group(3) != null;

      String launchUrlPrefix = '';
      if (isEmail) {
        launchUrlPrefix = 'mailto:';
      } else if (isPhone && !isUrl && !isEmail) {
        launchUrlPrefix = 'tel:';
      } else {
        if (!matchedText.startsWith('http://') &&
            !matchedText.startsWith('https://')) {
          launchUrlPrefix = 'https://';
        }
      }

      spans.add(
        TextSpan(
          text: matchedText,
          style: style.copyWith(
            color: theme.link,
            decoration: TextDecoration.underline,
            decorationColor: theme.link,
          ),
          recognizer: TapGestureRecognizer()
            ..onTap = () {
              var finalQuery = matchedText.trim();
              openUrl('$launchUrlPrefix$finalQuery');
            },
        ),
      );

      lastMatchEnd = match.end;
    }

    if (lastMatchEnd < text.length) {
      spans.add(TextSpan(
        text: text.substring(lastMatchEnd),
        style: style,
      ));
    }

    return spans;
  }
}
