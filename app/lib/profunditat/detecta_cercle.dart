// Troba la moneda quan el fons és goma negra: la moneda és el disc clar, i la goma
// en tapa un tros amb una vora recta, la línia de la goma.
//
// Es busca la taca clara més gran, es tiren raigs des del seu centre fins a la vora
// (afinada amb precisió de subpíxel a la foto sencera) i els punts es reparteixen:
// els que fan un cercle són la vora de la moneda; els que queden per dins, en recta,
// són la goma. Els punts van a mesuraMoneda, la mateixa geometria que si es
// marquessin a mà. Si alguna cosa no quadra, no es proposa res.

import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' show Offset;

import 'moneda.dart';

typedef PropostaMoneda = ({List<Offset> vora, (Offset, Offset) goma});

/// Costat llarg de la còpia reduïda on es busca la taca.
const _costatReduit = 400;
const _raigs = 360;

/// Diferència mínima de lluminositat entre la moneda i la goma (0 a 255).
const _contrastMinim = 50.0;

PropostaMoneda? detectaMonedaClara(Uint8List rgba, int ample, int alt) {
  final k = max(1.0, max(ample, alt) / _costatReduit);
  final w = (ample / k).floor(), h = (alt / k).floor();
  if (w < 20 || h < 20) return null;

  double llum(int i) =>
      0.299 * rgba[i] + 0.587 * rgba[i + 1] + 0.114 * rgba[i + 2];

  // Còpia reduïda: mitjana de cada bloc.
  final reduida = Float32List(w * h);
  for (var y = 0; y < h; y++) {
    final y0 = (y * k).floor(), y1 = min(alt, ((y + 1) * k).ceil());
    for (var x = 0; x < w; x++) {
      final x0 = (x * k).floor(), x1 = min(ample, ((x + 1) * k).ceil());
      var s = 0.0;
      for (var j = y0; j < y1; j++) {
        for (var i = x0; i < x1; i++) {
          s += llum((j * ample + i) * 4);
        }
      }
      reduida[y * w + x] = s / ((y1 - y0) * (x1 - x0));
    }
  }

  final llindar = _otsu(reduida);
  if (llindar == null) return null;
  final (tall, fosc, clar) = llindar;
  if (clar - fosc < _contrastMinim) return null;

  final taca = _tacaMesGran(reduida, w, h, tall);
  if (taca == null) return null;
  final (mascara, area, centreReduit) = taca;
  // Massa petita per ser la moneda (o massa gran: és el fons).
  if (area < 150 || area > 0.6 * w * h) return null;

  // Raigs: primer a la còpia reduïda, després s'afina a la foto sencera.
  double llumFina(double x, double y) {
    final x0 = x.floor().clamp(0, ample - 2), y0 = y.floor().clamp(0, alt - 2);
    final fx = (x - x0).clamp(0.0, 1.0), fy = (y - y0).clamp(0.0, 1.0);
    final a = llum((y0 * ample + x0) * 4), b = llum((y0 * ample + x0 + 1) * 4);
    final c = llum(((y0 + 1) * ample + x0) * 4);
    final d = llum(((y0 + 1) * ample + x0 + 1) * 4);
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy;
  }

  final mig = (fosc + clar) / 2;
  final centre = (centreReduit + const Offset(.5, .5)) * k;
  final punts = <Offset>[];
  for (var i = 0; i < _raigs; i++) {
    final a = i * 2 * pi / _raigs;
    final dx = cos(a), dy = sin(a);
    // Fins on surt de la taca, a la còpia reduïda.
    var t = 0.0;
    var vora = false;
    while (true) {
      final x = (centreReduit.dx + .5 + dx * t).floor();
      final y = (centreReduit.dy + .5 + dy * t).floor();
      if (x < 0 || y < 0 || x >= w || y >= h) break;
      if (!mascara[y * w + x]) {
        vora = true;
        break;
      }
      t += .5;
    }
    if (!vora) continue; // el raig surt de la foto: la vora no es veu.
    // Afinat: el pas de clar a fosc més a prop del que ha dit la còpia reduïda.
    final aprox = t * k;
    const pas = .25;
    double? creua;
    var anterior = double.nan;
    for (var s = max(0.0, aprox - 3 * k); s <= aprox + 3 * k; s += pas) {
      final x = centre.dx + dx * s, y = centre.dy + dy * s;
      if (x < 0 || y < 0 || x > ample - 1 || y > alt - 1) break;
      final v = llumFina(x, y);
      if (!anterior.isNaN && anterior >= mig && v < mig) {
        final s0 = s - pas + pas * (anterior - mig) / (anterior - v);
        if (creua == null || (s0 - aprox).abs() < (creua - aprox).abs()) {
          creua = s0;
        }
      }
      anterior = v;
    }
    if (creua != null) {
      punts.add(centre + Offset(dx, dy) * creua);
    }
  }
  if (punts.length < _raigs / 3) return null;

  // El radi d'un disc de la mateixa àrea: la moneda en fa entre 1 i 1,7 vegades.
  final radiTaca = sqrt(area / pi) * k;
  final tolerancia = max(1.5, .01 * radiTaca);
  final cercle = _cercleRansac(punts, radiTaca, tolerancia);
  if (cercle == null) return null;
  final arc = <Offset>[], dins = <Offset>[];
  for (final p in punts) {
    final d = (p - cercle.centre).distance - cercle.radi;
    if (d.abs() <= tolerancia) {
      arc.add(p);
    } else if (d < -tolerancia) {
      dins.add(p);
    }
  }
  final goma = _recta(dins, tolerancia);
  if (goma == null || arc.length < 12) return null;
  final (a, b) = goma;
  if ((b - a).distance < .3 * cercle.radi) return null;

  // Prou punts de l'arc per a l'ajust, sense carregar la pantalla.
  final salt = max(1, arc.length ~/ 72);
  return (
    vora: [for (var i = 0; i < arc.length; i += salt) arc[i]],
    goma: goma,
  );
}

/// Llindar d'Otsu i la mitjana de cada costat. Null si la imatge és plana.
(double, double, double)? _otsu(Float32List v) {
  final histograma = List<int>.filled(256, 0);
  for (final x in v) {
    histograma[x.round().clamp(0, 255)]++;
  }
  final total = v.length;
  var sumaTotal = 0.0;
  for (var i = 0; i < 256; i++) {
    sumaTotal += i * histograma[i];
  }
  var pesFosc = 0, sumaFosc = 0.0, millor = -1.0;
  (double, double, double)? resultat;
  for (var t = 0; t < 255; t++) {
    pesFosc += histograma[t];
    if (pesFosc == 0) continue;
    final pesClar = total - pesFosc;
    if (pesClar == 0) break;
    sumaFosc += t * histograma[t];
    final mFosc = sumaFosc / pesFosc;
    final mClar = (sumaTotal - sumaFosc) / pesClar;
    final entre = pesFosc * pesClar * (mFosc - mClar) * (mFosc - mClar);
    if (entre > millor) {
      millor = entre;
      resultat = (t + .5, mFosc, mClar);
    }
  }
  return resultat;
}

/// La taca clara més gran, amb els forats omplerts (relleu i reflexos de la
/// moneda). Torna la màscara, l'àrea i el centre de masses.
(List<bool>, int, Offset)? _tacaMesGran(
  Float32List v,
  int w,
  int h,
  double llindar,
) {
  final etiqueta = Int32List(w * h);
  var millor = 0, areaMillor = 0;
  var actual = 0;
  final pila = <int>[];
  for (var i = 0; i < w * h; i++) {
    if (etiqueta[i] != 0 || v[i] < llindar) continue;
    actual++;
    var area = 0;
    etiqueta[i] = actual;
    pila.add(i);
    while (pila.isNotEmpty) {
      final p = pila.removeLast();
      area++;
      final x = p % w, y = p ~/ w;
      for (final q in [
        if (x > 0) p - 1,
        if (x < w - 1) p + 1,
        if (y > 0) p - w,
        if (y < h - 1) p + w,
      ]) {
        if (etiqueta[q] == 0 && v[q] >= llindar) {
          etiqueta[q] = actual;
          pila.add(q);
        }
      }
    }
    if (area > areaMillor) {
      areaMillor = area;
      millor = actual;
    }
  }
  if (millor == 0) return null;

  // El que no és la taca i no toca la vora de la foto és un forat de la taca.
  final fora = List<bool>.filled(w * h, false);
  for (var x = 0; x < w; x++) {
    for (final y in [0, h - 1]) {
      if (etiqueta[y * w + x] != millor && !fora[y * w + x]) {
        fora[y * w + x] = true;
        pila.add(y * w + x);
      }
    }
  }
  for (var y = 0; y < h; y++) {
    for (final x in [0, w - 1]) {
      if (etiqueta[y * w + x] != millor && !fora[y * w + x]) {
        fora[y * w + x] = true;
        pila.add(y * w + x);
      }
    }
  }
  while (pila.isNotEmpty) {
    final p = pila.removeLast();
    final x = p % w, y = p ~/ w;
    for (final q in [
      if (x > 0) p - 1,
      if (x < w - 1) p + 1,
      if (y > 0) p - w,
      if (y < h - 1) p + w,
    ]) {
      if (!fora[q] && etiqueta[q] != millor) {
        fora[q] = true;
        pila.add(q);
      }
    }
  }
  final mascara = List<bool>.generate(w * h, (i) => !fora[i]);
  var sx = 0.0, sy = 0.0, area = 0;
  for (var i = 0; i < w * h; i++) {
    if (!mascara[i]) continue;
    sx += i % w;
    sy += i ~/ w;
    area++;
  }
  return (mascara, area, Offset(sx / area, sy / area));
}

/// El cercle que passa per més punts (RANSAC), reajustat amb tots els seus punts.
/// Només val un radi d'acord amb la mida de la taca.
Cercle? _cercleRansac(List<Offset> punts, double radiTaca, double tol) {
  bool versemblant(Cercle c) =>
      c.radi >= .9 * radiTaca && c.radi <= 1.8 * radiTaca;
  final aleatori = Random(1);
  Cercle? millor;
  var millorsDins = 0;
  for (var intent = 0; intent < 400; intent++) {
    final i = aleatori.nextInt(punts.length);
    final j = aleatori.nextInt(punts.length);
    final l = aleatori.nextInt(punts.length);
    if (i == j || j == l || i == l) continue;
    final c = ajustaCercle([punts[i], punts[j], punts[l]]);
    if (c == null || !versemblant(c)) continue;
    var dins = 0;
    for (final p in punts) {
      if (((p - c.centre).distance - c.radi).abs() <= tol) dins++;
    }
    if (dins > millorsDins) {
      millorsDins = dins;
      millor = c;
    }
  }
  var c = millor;
  for (var volta = 0; volta < 2 && c != null; volta++) {
    final cc = c;
    final bons = [
      for (final p in punts)
        if (((p - cc.centre).distance - cc.radi).abs() <= tol) p,
    ];
    c = ajustaCercle(bons);
  }
  return c != null && versemblant(c) ? c : null;
}

/// Recta per mínims quadrats (eix principal) i els seus dos extrems. Null si els
/// punts són pocs o no fan una recta.
(Offset, Offset)? _recta(List<Offset> punts, double tolerancia) {
  var bons = punts;
  for (var volta = 0; volta < 3; volta++) {
    if (bons.length < 8) return null;
    final m = bons.reduce((a, b) => a + b) / bons.length.toDouble();
    var sxx = 0.0, sxy = 0.0, syy = 0.0;
    for (final p in bons) {
      final d = p - m;
      sxx += d.dx * d.dx;
      sxy += d.dx * d.dy;
      syy += d.dy * d.dy;
    }
    final angle = .5 * atan2(2 * sxy, sxx - syy);
    final u = Offset(cos(angle), sin(angle));
    final n = Offset(-u.dy, u.dx);
    double dist(Offset p) => ((p - m).dx * n.dx + (p - m).dy * n.dy).abs();
    final seguents = [
      for (final p in bons)
        if (dist(p) <= 2 * tolerancia) p,
    ];
    if (seguents.length == bons.length || volta == 2) {
      if (seguents.length < 8) return null;
      final llunys = seguents.map((p) => (p - m).dx * u.dx + (p - m).dy * u.dy);
      final a = llunys.reduce(min), b = llunys.reduce(max);
      return (m + u * a, m + u * b);
    }
    bons = seguents;
  }
  return null;
}
