// Nocterm does not export its terminal-cell width measurement publicly.
// ignore: implementation_imports
import 'package:nocterm/src/utils/unicode_width.dart';

int terminalTextWidth(String text) => UnicodeWidth.stringWidth(text);

int terminalGraphemeWidth(String grapheme) =>
    UnicodeWidth.graphemeWidth(grapheme);
