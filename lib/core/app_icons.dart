import 'package:flutter/widgets.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

enum AppIcon {
  shelf(PhosphorIconsLight.cube, PhosphorIconsFill.cube),
  collection(PhosphorIconsLight.squaresFour, PhosphorIconsFill.squaresFour),
  profile(PhosphorIconsLight.user, PhosphorIconsFill.user),
  one(PhosphorIconsLight.square, PhosphorIconsFill.square),
  table(PhosphorIconsLight.stack, PhosphorIconsFill.stack),
  shuffle(PhosphorIconsLight.shuffle, PhosphorIconsBold.shuffle),
  sort(PhosphorIconsLight.arrowsDownUp, PhosphorIconsBold.arrowsDownUp),
  back(PhosphorIconsLight.caretLeft, PhosphorIconsBold.caretLeft),
  more(PhosphorIconsLight.dotsThree, PhosphorIconsBold.dotsThree),
  add(PhosphorIconsLight.plus, PhosphorIconsBold.plus),
  close(PhosphorIconsLight.x, PhosphorIconsBold.x),
  photo(PhosphorIconsLight.image, PhosphorIconsFill.image),
  arrow(PhosphorIconsLight.arrowRight, PhosphorIconsBold.arrowRight),
  favorite(PhosphorIconsLight.star, PhosphorIconsFill.star),
  menu(PhosphorIconsLight.list, PhosphorIconsBold.list),
  darkMode(PhosphorIconsLight.moon, PhosphorIconsFill.moon),
  signOut(PhosphorIconsLight.signOut, PhosphorIconsBold.signOut),
  delete(PhosphorIconsLight.trash, PhosphorIconsFill.trash);

  const AppIcon(this.line, this.solid);
  final IconData line;
  final IconData solid;
}
