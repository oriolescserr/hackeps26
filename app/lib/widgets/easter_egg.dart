// EASTER EGG: tocar cinc cops seguits el logotip de la HackEPS (pantalla
// d'informació) converteix els textos de l'app en lorem ipsum. Cinc tocs seguits
// més els tornen. No es desa enlloc: en tancar l'app, tot torna com abans.
// L'informe en PDF no canvia mai.

import 'package:flutter/material.dart' as m;
import 'package:flutter/widgets.dart';

import '../core/lorem.dart';

/// EASTER EGG: si està actiu, i els tocs que porta.
class EasterEgg extends ChangeNotifier {
  static const _tocs = 5;

  /// Més separats que això, els tocs ja no són seguits.
  static const _pausa = Duration(seconds: 1);

  bool _actiu = false;
  int _seguits = 0;
  DateTime? _darrer;

  bool get actiu => _actiu;

  /// Un toc al logotip.
  void toc(DateTime ara) {
    final seguit = _darrer != null && ara.difference(_darrer!) <= _pausa;
    _seguits = seguit ? _seguits + 1 : 1;
    _darrer = ara;
    if (_seguits < _tocs) return;
    _seguits = 0;
    _darrer = null;
    _actiu = !_actiu;
    notifyListeners();
  }
}

/// EASTER EGG: només viu en memòria.
final easterEgg = EasterEgg();

/// EASTER EGG: va per sobre de totes les pantalles i les redibuixa quan canvia.
class AmbitEasterEgg extends InheritedNotifier<EasterEgg> {
  AmbitEasterEgg({super.key, required super.child})
    : super(notifier: easterEgg);
}

bool _actiu(BuildContext context) {
  context.dependOnInheritedWidgetOfExactType<AmbitEasterEgg>();
  return easterEgg.actiu;
}

/// EASTER EGG: per als textos que no són un widget (etiquetes de les caselles).
String textEgg(BuildContext context, String text) =>
    _actiu(context) ? loremIpsum(text) : text;

/// EASTER EGG: substitueix el `Text` de Flutter a les pantalles. Fa el mateix, i
/// amb l'easter egg actiu ensenya lorem ipsum.
class Text extends StatelessWidget {
  const Text(
    String this.data, {
    super.key,
    this.style,
    this.strutStyle,
    this.textAlign,
    this.maxLines,
    this.softWrap,
    this.overflow,
    this.semanticsLabel,
  }) : textSpan = null;

  const Text.rich(
    InlineSpan this.textSpan, {
    super.key,
    this.style,
    this.strutStyle,
    this.textAlign,
    this.maxLines,
    this.softWrap,
    this.overflow,
    this.semanticsLabel,
  }) : data = null;

  final String? data;
  final InlineSpan? textSpan;
  final TextStyle? style;
  final StrutStyle? strutStyle;
  final TextAlign? textAlign;
  final int? maxLines;
  final bool? softWrap;
  final TextOverflow? overflow;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final egg = _actiu(context);
    if (textSpan case final span?) {
      return m.Text.rich(
        egg ? _loremSpan(span) : span,
        style: style,
        strutStyle: strutStyle,
        textAlign: textAlign,
        maxLines: maxLines,
        softWrap: softWrap,
        overflow: overflow,
        semanticsLabel: semanticsLabel,
      );
    }
    return m.Text(
      egg ? loremIpsum(data!) : data!,
      style: style,
      strutStyle: strutStyle,
      textAlign: textAlign,
      maxLines: maxLines,
      softWrap: softWrap,
      overflow: overflow,
      semanticsLabel: semanticsLabel,
    );
  }
}

/// EASTER EGG: el lorem d'un text amb trossos d'estils diferents, sense
/// repetir el començament a cada tros.
InlineSpan _loremSpan(InlineSpan arrel) {
  var des = 0;
  InlineSpan canvia(InlineSpan span) {
    if (span is! TextSpan) return span;
    String? text = span.text;
    if (text != null) {
      final n = paraulesAmbLletres(text);
      text = loremIpsum(text, des: des);
      des += n;
    }
    return TextSpan(
      text: text,
      children: span.children?.map(canvia).toList(),
      style: span.style,
      recognizer: span.recognizer,
      semanticsLabel: span.semanticsLabel,
    );
  }

  return canvia(arrel);
}
