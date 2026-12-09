import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';

class AppColors {
  static const background = Color(0xFFF4F4F2);
  static const backgroundBottom = Color(0xFFE8E8E5);
  static const ink = Color(0xFF111111);
  static const secondary = Color(0xFF8A8A8E);
  static const hairline = Color(0x1A000000);
}

class AppText {
  static const title = TextStyle(
    fontSize: 26,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.8,
    color: AppColors.ink,
  );
  static const body = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.3,
    color: AppColors.ink,
  );
  static const secondary = TextStyle(
    fontSize: 15,
    letterSpacing: -0.3,
    color: AppColors.secondary,
  );
  static const caption = TextStyle(
    fontSize: 12,
    letterSpacing: -0.1,
    color: AppColors.secondary,
  );
  static const captionInk = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.1,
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
        fontSize: 15,
        letterSpacing: -0.3,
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
