import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'reader_layout.dart';

class ReaderPageContent extends StatelessWidget {
  final String text;
  final TextStyle textStyle;
  final ReaderLayoutSpec layoutSpec;

  const ReaderPageContent({
    super.key,
    required this.text,
    required this.textStyle,
    required this.layoutSpec,
  });

  @override
  Widget build(BuildContext context) {
    if (layoutSpec.isAndroidStaticLayout && Platform.isAndroid) {
      return AndroidView(
        key: ValueKey(layoutSpec.bindingKeyForText(text)),
        viewType: 'velora/reader_page',
        creationParams: layoutSpec.toAndroidParams(text),
        creationParamsCodec: const StandardMessageCodec(),
      );
    }
    return RichText(
      text: TextSpan(text: text, style: textStyle),
      textDirection: layoutSpec.textDirection,
      textScaler: MediaQuery.textScalerOf(context),
      locale: Localizations.maybeLocaleOf(context),
      strutStyle: StrutStyle.fromTextStyle(textStyle, forceStrutHeight: true),
      textHeightBehavior: const TextHeightBehavior(
        applyHeightToFirstAscent: true,
        applyHeightToLastDescent: true,
      ),
    );
  }
}
