import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';

class AppPalette {
  const AppPalette._({
    required this.brightness,
    required this.background,
    required this.backgroundBottom,
    required this.ink,
    required this.secondary,
    required this.hairline,
    required this.danger,
    required this.packEdge,
  });

  static const light = AppPalette._(
    brightness: Brightness.light,
    background: Color(0xFFEFEDE8),
    backgroundBottom: Color(0xFFE2DFD8),
    ink: Color(0xFF1E1D1B),
    secondary: Color(0xFF85837D),
    hairline: Color(0x261E1D1B),
    danger: Color(0xFFC0392B),
    packEdge: Color(0x00FFFFFF),
  );

  static const dark = AppPalette._(
    brightness: Brightness.dark,
    background: Color(0xFF2A2926),
    backgroundBottom: Color(0xFF1F1E1B),
    ink: Color(0xFFF1EFEA),
    secondary: Color(0xFF9C9992),
    hairline: Color(0x2EF1EFEA),
    danger: Color(0xFFE8604F),
    packEdge: Color(0x24FFFFFF),
  );

  final Brightness brightness;
  final Color background;
  final Color backgroundBottom;
  final Color ink;
  final Color secondary;
  final Color hairline;
  final Color danger;
  final Color packEdge;

  bool get isDark => brightness == Brightness.dark;

  SystemUiOverlayStyle get statusBar =>
      isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark;
}

class AppText {
  const AppText(this._colors);

  final AppPalette _colors;

  static const family = 'JetBrainsMono';

  TextStyle get title => TextStyle(
    fontFamily: family,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.6,
    color: _colors.ink,
  );
  TextStyle get body => TextStyle(
    fontFamily: family,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: _colors.ink,
  );
  TextStyle get secondary =>
      TextStyle(fontFamily: family, fontSize: 14, color: _colors.secondary);
  TextStyle get caption => TextStyle(
    fontFamily: family,
    fontSize: 11.5,
    letterSpacing: 0.2,
    color: _colors.secondary,
  );
  TextStyle get captionInk => TextStyle(
    fontFamily: family,
    fontSize: 11.5,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.2,
    color: _colors.ink,
  );
  TextStyle get tag => TextStyle(
    fontFamily: family,
    fontSize: 11,
    letterSpacing: 0.4,
    color: _colors.secondary,
  );
  TextStyle get heading => TextStyle(
    fontFamily: family,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    letterSpacing: 2,
    color: _colors.ink,
  );
  TextStyle get display => TextStyle(
    fontFamily: family,
    fontSize: 26,
    fontWeight: FontWeight.w700,
    letterSpacing: 1,
    height: 1.1,
    color: _colors.ink,
  );
  TextStyle get label => TextStyle(
    fontFamily: family,
    fontSize: 13,
    letterSpacing: 1.2,
    color: _colors.ink,
  );
}

extension AppStyle on BuildContext {
  AppPalette get colors => CupertinoTheme.brightnessOf(this) == Brightness.dark
      ? AppPalette.dark
      : AppPalette.light;

  AppText get text => AppText(colors);
}

class AppTheme {
  static CupertinoThemeData of(AppPalette colors) => CupertinoThemeData(
    brightness: colors.brightness,
    primaryColor: colors.ink,
    scaffoldBackgroundColor: colors.background,
    textTheme: CupertinoTextThemeData(
      primaryColor: colors.ink,
      textStyle: const CupertinoTextThemeData().textStyle.copyWith(
        fontFamily: AppText.family,
        fontSize: 14,
        letterSpacing: 0,
        color: colors.ink,
      ),
      actionTextStyle: const CupertinoTextThemeData().actionTextStyle.copyWith(
        fontFamily: AppText.family,
        fontSize: 14,
        letterSpacing: 0,
        color: colors.ink,
      ),
    ),
  );
}

class AppScrollBehavior extends CupertinoScrollBehavior {
  const AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => PointerDeviceKind.values.toSet();
}
