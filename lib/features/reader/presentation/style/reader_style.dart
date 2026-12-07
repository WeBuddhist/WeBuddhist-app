import 'package:flutter/material.dart';
import 'package:flutter_pecha/features/reader/presentation/style/reader_palette.dart';
import 'package:flutter_pecha/features/reader/presentation/style/reader_typography.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

export 'package:flutter_pecha/features/reader/presentation/style/reader_palette.dart';
export 'package:flutter_pecha/features/reader/presentation/style/reader_typography.dart';

/// The reader's colours and text metrics, as one widget reads them.
class ReaderStyle {
  const ReaderStyle({required this.palette, required this.type});

  final ReaderPalette palette;
  final ReaderTypography type;

  /// A ritual direction between verses in [language], written in [script].
  /// Nothing draws one yet: the texts do not mark their directions.
  TextStyle instructionText(String language, ReaderScript script) {
    final metrics = type.instruction(script);
    return TextStyle(
      fontSize: metrics.fontSize,
      height: metrics.height,
      fontStyle: metrics.fontStyle,
      fontFamily: type.family(language, script: script),
      color: palette.instruction,
    );
  }

  /// The style at [context], following the reader's settings via [ref],
  /// for the text [ReaderChineseScope] says [context] is in.
  static ReaderStyle of(BuildContext context, WidgetRef ref) => ReaderStyle(
    palette: ReaderPalette.resolve(Theme.of(context), ref),
    type: ReaderTypography.resolve(
      ref,
      chinese: ReaderChineseScope.of(context),
    ),
  );

  /// The app theme at [context] with the reader's page background, for a
  /// screen that shows a reader.
  static ThemeData theme(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final background = ReaderPalette.resolve(theme, ref).background;
    return theme.copyWith(
      scaffoldBackgroundColor: background,
      appBarTheme: theme.appBarTheme.copyWith(backgroundColor: background),
    );
  }
}

/// Tells the reader's lines below it whether the text they belong to is
/// Simplified Chinese, so a line with only characters both scripts share
/// takes its text's font rather than guessing from itself.
class ReaderChineseScope extends InheritedWidget {
  const ReaderChineseScope({
    super.key,
    required this.scripts,
    required super.child,
  });

  final ReaderChineseScripts scripts;

  /// The scripts of the text at [context]; [ReaderChineseScripts.none]
  /// outside any text.
  static ReaderChineseScripts of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<ReaderChineseScope>()
          ?.scripts ??
      ReaderChineseScripts.none;

  @override
  bool updateShouldNotify(ReaderChineseScope oldWidget) =>
      scripts != oldWidget.scripts;
}
