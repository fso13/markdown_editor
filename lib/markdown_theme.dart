import 'package:flutter/material.dart';

class MarkdownTheme extends ThemeExtension<MarkdownTheme> {
  final TextStyle heading1;
  final TextStyle heading2;
  final TextStyle heading3;
  final TextStyle paragraph;
  final TextStyle blockquote;
  final TextStyle code;
  final TextStyle link;
  final DividerThemeData divider;

  const MarkdownTheme({
    required this.heading1,
    required this.heading2,
    required this.heading3,
    required this.paragraph,
    required this.blockquote,
    required this.code,
    required this.link,
    required this.divider,
  });

  @override
  ThemeExtension<MarkdownTheme> copyWith({
    TextStyle? heading1,
    TextStyle? heading2,
    TextStyle? heading3,
    TextStyle? paragraph,
    TextStyle? blockquote,
    TextStyle? code,
    TextStyle? link,
    DividerThemeData? divider,
  }) {
    return MarkdownTheme(
      heading1: heading1 ?? this.heading1,
      heading2: heading2 ?? this.heading2,
      heading3: heading3 ?? this.heading3,
      paragraph: paragraph ?? this.paragraph,
      blockquote: blockquote ?? this.blockquote,
      code: code ?? this.code,
      link: link ?? this.link,
      divider: divider ?? this.divider,
    );
  }

  @override
  ThemeExtension<MarkdownTheme> lerp(
      ThemeExtension<MarkdownTheme>? other, double t) {
    if (other is! MarkdownTheme) {
      return this;
    }
    return MarkdownTheme(
      heading1: TextStyle.lerp(heading1, other.heading1, t)!,
      heading2: TextStyle.lerp(heading2, other.heading2, t)!,
      heading3: TextStyle.lerp(heading3, other.heading3, t)!,
      paragraph: TextStyle.lerp(paragraph, other.paragraph, t)!,
      blockquote: TextStyle.lerp(blockquote, other.blockquote, t)!,
      code: TextStyle.lerp(code, other.code, t)!,
      link: TextStyle.lerp(link, other.link, t)!,
      divider: DividerThemeData.lerp(divider, other.divider, t),
    );
  }
}