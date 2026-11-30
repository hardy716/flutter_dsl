import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as modern;

/// The `TextTheme` slots the `String` text extensions expose.
///
/// Lets callers name a text style without naming `material_ui` directly, so
/// the Material dependency stays confined to this file. The `display*` slots
/// are deliberately absent, because no extension exposes them.
enum TextThemeSlot {
  headlineLarge,
  headlineMedium,
  headlineSmall,
  titleLarge,
  titleMedium,
  titleSmall,
  bodyLarge,
  bodyMedium,
  bodySmall,
  labelLarge,
  labelMedium,
  labelSmall,
}

/// Resolves [slot] from the ambient `material_ui` theme.
///
/// The return is nullable because that is what `Text(style:)` accepts; in
/// practice a resolved `TextTheme` supplies every slot, since `ThemeData`
/// merges a partial `textTheme` over its typography defaults.
///
/// With no `Theme` ancestor this yields `ThemeData.fallback()` typography —
/// and in a `cupertino_ui` app, a Material theme derived from the ambient
/// Cupertino theme, because `material_ui`'s `Theme.of` handles that itself.
TextStyle? resolveTextThemeStyle(BuildContext context, TextThemeSlot slot) =>
    _fromModern(modern.Theme.of(context).textTheme, slot);

TextStyle? _fromModern(modern.TextTheme theme, TextThemeSlot slot) =>
    switch (slot) {
      TextThemeSlot.headlineLarge => theme.headlineLarge,
      TextThemeSlot.headlineMedium => theme.headlineMedium,
      TextThemeSlot.headlineSmall => theme.headlineSmall,
      TextThemeSlot.titleLarge => theme.titleLarge,
      TextThemeSlot.titleMedium => theme.titleMedium,
      TextThemeSlot.titleSmall => theme.titleSmall,
      TextThemeSlot.bodyLarge => theme.bodyLarge,
      TextThemeSlot.bodyMedium => theme.bodyMedium,
      TextThemeSlot.bodySmall => theme.bodySmall,
      TextThemeSlot.labelLarge => theme.labelLarge,
      TextThemeSlot.labelMedium => theme.labelMedium,
      TextThemeSlot.labelSmall => theme.labelSmall,
    };
