import 'package:flutter/material.dart';

part 'app_colors.dart';

/// The app theme, from [ColorsDefine]: Material widgets (AppBar, buttons,
/// fields) then use the brand colors. Fonts and shared styles go here too.
ThemeData appTheme(Brightness brightness) {
  final colors = ColorsDefine.of(brightness);
  return ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: colors.primary,
      primary: colors.primary,
      surface: colors.background,
      onSurface: colors.text,
      brightness: brightness,
    ),
  );
}

extension BuildContextResource on BuildContext {
  ColorsDefine get colors => ColorsDefine.of(Theme.of(this).brightness);
}
