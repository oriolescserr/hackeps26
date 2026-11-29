// EASTER EGG: text de farciment amb tantes paraules com l'original.

const _lorem = [
  'lorem', 'ipsum', 'dolor', 'sit', 'amet', 'consectetur', 'adipiscing', 'elit',
  'sed', 'do', 'eiusmod', 'tempor', 'incididunt', 'ut', 'labore', 'et',
  'dolore', 'magna', 'aliqua', 'enim', 'ad', 'minim', 'veniam', 'quis',
  'nostrud', 'exercitation', 'ullamco', 'laboris', 'nisi', 'aliquip', //
];

final _paraula = RegExp(r'\S+');
final _lletra = RegExp(r'\p{L}', unicode: true);
final _puntuacio = RegExp(r'[.,:;!?…]*$');

/// EASTER EGG: canvia cada paraula de [text] per una de lorem ipsum. Els números,
/// els símbols, els espais, la puntuació final i les majúscules es queden igual.
/// [des] és la paraula del lorem per on es comença.
String loremIpsum(String text, {int des = 0}) {
  var i = des;
  return text.replaceAllMapped(_paraula, (m) {
    final original = m[0]!;
    if (!_lletra.hasMatch(original)) return original;
    var nova = _lorem[i++ % _lorem.length];
    final primera = _lletra.firstMatch(original)![0]!;
    if (original.length > 1 && original == original.toUpperCase()) {
      nova = nova.toUpperCase();
    } else if (primera != primera.toLowerCase()) {
      nova = nova[0].toUpperCase() + nova.substring(1);
    }
    return '$nova${_puntuacio.stringMatch(original)}';
  });
}

/// EASTER EGG: quantes paraules de [text] canvia [loremIpsum].
int paraulesAmbLletres(String text) =>
    _paraula.allMatches(text).where((m) => _lletra.hasMatch(m[0]!)).length;
