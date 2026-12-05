import 'package:flutter/painting.dart';

/// The text roles of Home and its sheets (C4, docs/design/c4-spec.md §1.3).
///
/// C4 sets Home in 19 / 17 / 15 / 14 / 13 / 12, which the Material
/// [TextTheme] (20 / 16 / 14 / 12) doesn't carry, so Home names its own
/// roles here instead of hand-setting sizes. Amounts never use these: they
/// take [AppTypography]'s money and figure roles (tabular figures).
///
/// No family and no colour: each role inherits Bricolage from the theme's
/// [DefaultTextStyle], and the widget picks ink or muted.
///
/// | Role         | Size / line | Weight | Used for                               |
/// | ------------ | ----------- | ------ | -------------------------------------- |
/// | [sheetTitle] | 20 / 1.25   | 700    | A Home sheet's title                   |
/// | [heading]    | 19 / 1.3    | 700    | Home section titles (Coming up, Today) |
/// | [word]       | 17 / 1.2    | 600    | "today" after the figure               |
/// | [rowTitle]   | 15 / 1.3    | 600    | Row titles, notice titles, chip names  |
/// | [action]     | 15          | 700    | Text links and sheet buttons           |
/// | [bodyLarge]  | 15 / 1.45   | 400    | Empty-state lines, working lines       |
/// | [body]       | 14 / 1.45   | 400    | Explanations under a section           |
/// | [meta]       | 13 / 1.35   | 400    | Dates, times and subs under a title    |
/// | [status]     | 13          | 700    | Status words (On track, Set aside)     |
/// | [caption]    | 12          | 500    | "in all" under an amount               |
abstract final class LineType {
  static const TextStyle sheetTitle = TextStyle(
    fontSize: 20,
    height: 1.25,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
  );

  static const TextStyle heading = TextStyle(
    fontSize: 19,
    height: 1.3,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.19,
  );

  static const TextStyle word = TextStyle(
    fontSize: 17,
    height: 1.2,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle rowTitle = TextStyle(
    fontSize: 15,
    height: 1.3,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle action = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w700,
  );

  static const TextStyle bodyLarge = TextStyle(fontSize: 15, height: 1.45);

  static const TextStyle body = TextStyle(fontSize: 14, height: 1.45);

  static const TextStyle meta = TextStyle(fontSize: 13, height: 1.35);

  static const TextStyle status = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w700,
  );

  static const TextStyle caption = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
  );
}
