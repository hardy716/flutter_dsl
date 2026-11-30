import 'package:flutter/widgets.dart';

import 'theme/material_theme_resolver.dart';

/// Theme-aware `Text` constructors on [String], pulling styles from the
/// nearest Material theme's `textTheme`. Pair with the chainable per-property
/// overrides in `text_styling_extensions.dart` for compact overrides.
///
/// Works whether the surrounding app themes itself with `package:material_ui`
/// or with the deprecated in-framework `package:flutter/material.dart`;
/// support for the latter is removed in v2.0 and logs a one-time notice in
/// debug builds.
///
/// ```dart
/// 'Heading'.titleLarge(context).fontSize(28).textColor(Theme.of(context).colorScheme.primary);
/// ```
extension StringTextExtensions on String {
  /// Uses the theme's `headlineLarge` text style.
  Text headlineLarge(BuildContext context) => Text(
    this,
    style: resolveTextThemeStyle(context, TextThemeSlot.headlineLarge),
  );

  /// Uses the theme's `headlineMedium` text style.
  Text headlineMedium(BuildContext context) => Text(
    this,
    style: resolveTextThemeStyle(context, TextThemeSlot.headlineMedium),
  );

  /// Uses the theme's `headlineSmall` text style.
  Text headlineSmall(BuildContext context) => Text(
    this,
    style: resolveTextThemeStyle(context, TextThemeSlot.headlineSmall),
  );

  /// Uses the theme's `titleLarge` text style.
  Text titleLarge(BuildContext context) => Text(
    this,
    style: resolveTextThemeStyle(context, TextThemeSlot.titleLarge),
  );

  /// Uses the theme's `titleMedium` text style.
  Text titleMedium(BuildContext context) => Text(
    this,
    style: resolveTextThemeStyle(context, TextThemeSlot.titleMedium),
  );

  /// Uses the theme's `titleSmall` text style.
  Text titleSmall(BuildContext context) => Text(
    this,
    style: resolveTextThemeStyle(context, TextThemeSlot.titleSmall),
  );

  /// Uses the theme's `bodyLarge` text style.
  Text bodyLarge(BuildContext context) => Text(
    this,
    style: resolveTextThemeStyle(context, TextThemeSlot.bodyLarge),
  );

  /// Uses the theme's `bodyMedium` text style.
  Text bodyMedium(BuildContext context) => Text(
    this,
    style: resolveTextThemeStyle(context, TextThemeSlot.bodyMedium),
  );

  /// Uses the theme's `bodySmall` text style.
  Text bodySmall(BuildContext context) => Text(
    this,
    style: resolveTextThemeStyle(context, TextThemeSlot.bodySmall),
  );

  /// Uses the theme's `labelLarge` text style.
  Text labelLarge(BuildContext context) => Text(
    this,
    style: resolveTextThemeStyle(context, TextThemeSlot.labelLarge),
  );

  /// Uses the theme's `labelMedium` text style.
  Text labelMedium(BuildContext context) => Text(
    this,
    style: resolveTextThemeStyle(context, TextThemeSlot.labelMedium),
  );

  /// Uses the theme's `labelSmall` text style.
  Text labelSmall(BuildContext context) => Text(
    this,
    style: resolveTextThemeStyle(context, TextThemeSlot.labelSmall),
  );
}
