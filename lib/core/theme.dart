import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';

class AppColors {
  static const background = Color(0xFFEFEDE8);
  static const backgroundBottom = Color(0xFFE2DFD8);
  static const ink = Color(0xFF1E1D1B);
  static const secondary = Color(0xFF85837D);
  static const hairline = Color(0x261E1D1B);
  static const danger = Color(0xFFC0392B);
}

class AppText {
  static const family = 'JetBrainsMono';

  static const title = TextStyle(
    fontFamily: family,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.6,
    color: AppColors.ink,
  );
  static const body = TextStyle(
    fontFamily: family,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: AppColors.ink,
  );
  static const secondary = TextStyle(
    fontFamily: family,
    fontSize: 14,
    color: AppColors.secondary,
  );
  static const caption = TextStyle(
    fontFamily: family,
    fontSize: 11.5,
    letterSpacing: 0.2,
    color: AppColors.secondary,
  );
  static const captionInk = TextStyle(
    fontFamily: family,
    fontSize: 11.5,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.2,
    color: AppColors.ink,
  );
  static const tag = TextStyle(
    fontFamily: family,
    fontSize: 11,
    letterSpacing: 0.4,
    color: AppColors.secondary,
  );
  static const heading = TextStyle(
    fontFamily: family,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    letterSpacing: 2,
    color: AppColors.ink,
  );
  static const display = TextStyle(
    fontFamily: family,
    fontSize: 26,
    fontWeight: FontWeight.w700,
    letterSpacing: 1,
    height: 1.1,
    color: AppColors.ink,
  );
  static const label = TextStyle(
    fontFamily: family,
    fontSize: 13,
    letterSpacing: 1.2,
    color: AppColors.ink,
  );
}

class AppTheme {
  static CupertinoThemeData get cupertino => CupertinoThemeData(
    brightness: Brightness.light,
    primaryColor: AppColors.ink,
    scaffoldBackgroundColor: AppColors.background,
    textTheme: CupertinoTextThemeData(
      primaryColor: AppColors.ink,
      textStyle: const CupertinoTextThemeData().textStyle.copyWith(
        fontFamily: AppText.family,
        fontSize: 14,
        letterSpacing: 0,
        color: AppColors.ink,
      ),
      actionTextStyle: const CupertinoTextThemeData().actionTextStyle.copyWith(
        fontFamily: AppText.family,
        fontSize: 14,
        letterSpacing: 0,
        color: AppColors.ink,
      ),
    ),
  );
}

class AppScrollBehavior extends CupertinoScrollBehavior {
  const AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => PointerDeviceKind.values.toSet();
}
