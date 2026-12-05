part of 'resources.dart';

class ColorsDefine {
  const ColorsDefine({
    required this.background,
    required this.text,
    required this.primary,
  });

  final Color background;
  final Color text;

  /// Text and accents on [background] (AppBar actions, text buttons), and the
  /// fill under the scheme's derived onPrimary (filled buttons): keep 4.5:1
  /// contrast with both, as both themes do.
  final Color primary;

  static const colorsLight = ColorsDefine(
    background: Colors.white,
    text: Colors.black,
    primary: Color(0xFF056EDB),
  );

  static const colorsDark = ColorsDefine(
    // Opaque: a translucent page background shows the page below during transitions.
    background: Color(0xFF121212),
    text: Colors.white,
    // The light primary, lighter (same hue): 0xFF056EDB is 3.8:1 here,
    // this one 7.2:1 (and 5.0:1 under onPrimary).
    primary: Color(0xFF50A4FB),
  );

  static ColorsDefine of(Brightness brightness) => switch (brightness) {
    Brightness.light => colorsLight,
    Brightness.dark => colorsDark,
  };
}
