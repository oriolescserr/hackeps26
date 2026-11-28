// Model del contracte: el JSON que intercanvien el mòbil i l'ordinador.
//
// La definició viva és contracte/vehicle.exemple.json. Qualsevol canvi aquí s'ha de
// fer també a servidor/src/rodi/model.py (vegeu contracte/README.md).

import 'dart:math';

import 'taules.dart';

typedef Json = Map<String, dynamic>;

const versioContracte = 1;

enum Posicio {
  de('DE', 'Davanter esquerre'),
  dd('DD', 'Davanter dret'),
  pe('PE', 'Posterior esquerre'),
  pd('PD', 'Posterior dret');

  const Posicio(this.codi, this.nom);
  final String codi;
  final String nom;

  static Posicio desDeCodi(String codi) =>
      values.firstWhere((p) => p.codi == codi);
}

/// D'on ve una dada. El nom de cada valor és el que va al JSON.
enum Origen { ocr, corregit, manual, foto }

enum Estat {
  correcte('correcte'),
  planificar('planificar'),
  canviar('canviar'),
  illegal('illegal'),
  senseDades('sense_dades');

  const Estat(this.codi);
  final String codi;

  static Estat desDeCodi(String codi) =>
      values.firstWhere((e) => e.codi == codi);
}

/// Semàfor de Rodi amb els llindars de contracte/taules.json.
Estat estatDeProfunditat(double? mm) {
  if (mm == null) return Estat.senseDades;
  final llindars = Taules.llindarsProfunditatMm;
  if (mm < llindars['illegal']!) return Estat.illegal;
  if (mm < llindars['canviar']!) return Estat.canviar;
  if (mm < llindars['planificar']!) return Estat.planificar;
  return Estat.correcte;
}

String normalitzaMatricula(String text) =>
    text.replaceAll(RegExp(r'[\s-]'), '').toUpperCase();

/// Consonants de la matrícula actual (sense vocals, ni Ñ, ni Q).
const _lletresActuals = 'BCDFGHJKLMNPRSTVWXYZ';

/// Codis de província de la matrícula antiga, inclosos els que ja no s'emeten.
const _provincies = {
  'A',
  'AB',
  'AL',
  'AV',
  'B',
  'BA',
  'BI',
  'BU',
  'C',
  'CA',
  'CC',
  'CE',
  'CO',
  'CR',
  'CS',
  'CU',
  'GC',
  'GE',
  'GI',
  'GR',
  'GU',
  'H',
  'HU',
  'J',
  'L',
  'LE',
  'LO',
  'LU',
  'M',
  'MA',
  'ML',
  'MU',
  'NA',
  'O',
  'OR',
  'OU',
  'P',
  'PM',
  'PO',
  'S',
  'SA',
  'SE',
  'SG',
  'SO',
  'SS',
  'T',
  'TE',
  'TF',
  'TO',
  'V',
  'VA',
  'VI',
  'Z',
  'ZA',
};

const errorMatricula =
    'La matrícula no és vàlida. Ha de ser 1234 BCD, o l\'antiga B 1234 CD.';

/// Posa els espais mentre s'escriu: `1234 BCD` o `B 1234 CD`.
String formataMatricula(String text) {
  final net = text.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
  if (net.isEmpty) return '';
  if (RegExp(r'^[0-9]').hasMatch(net)) {
    final digits = StringBuffer();
    final lletres = StringBuffer();
    for (final c in net.split('')) {
      if (digits.length < 4) {
        if (RegExp(r'[0-9]').hasMatch(c)) digits.write(c);
      } else if (lletres.length < 3 && RegExp(r'[A-Z]').hasMatch(c)) {
        lletres.write(c);
      }
    }
    if (lletres.isEmpty) return digits.toString();
    return '$digits $lletres';
  }

  var i = 0;
  var provincia = '';
  while (i < net.length &&
      RegExp(r'[A-Z]').hasMatch(net[i]) &&
      provincia.length < 2) {
    final prova = provincia + net[i];
    if (!_provincies.any((p) => p.startsWith(prova))) break;
    provincia = prova;
    i++;
  }
  if (provincia.isEmpty) return net.length <= 8 ? net : net.substring(0, 8);

  final digits = StringBuffer();
  final sufix = StringBuffer();
  for (final c in net.substring(i).split('')) {
    if (digits.length < 4) {
      if (RegExp(r'[0-9]').hasMatch(c)) digits.write(c);
    } else if (sufix.length < 2 && RegExp(r'[A-Z]').hasMatch(c)) {
      sufix.write(c);
    }
  }
  final out = StringBuffer(provincia);
  if (digits.isNotEmpty) out.write(' $digits');
  if (sufix.isNotEmpty) out.write(' $sufix');
  return out.toString();
}

/// Cert per a la matrícula actual (1234 BCD) i l'antiga de província (B 1234 CD).
bool matriculaEspanyola(String text) {
  final matricula = normalitzaMatricula(text);
  if (RegExp('^[0-9]{4}[$_lletresActuals]{3}\$').hasMatch(matricula)) {
    return true;
  }
  final antiga = RegExp(r'^([A-Z]{1,2})([0-9]{4})([A-Z]{1,2})$')
      .firstMatch(matricula);
  return antiga != null && _provincies.contains(antiga.group(1));
}

T? _opcional<T>(Object? valor, T Function(Json) llegeix) =>
    valor == null ? null : llegeix(valor as Json);

double? _decimal(Object? valor) => (valor as num?)?.toDouble();

// ---- Nivells 1 i 2: el que diu el flanc ----

class Mida {
  const Mida({
    required this.amplada,
    required this.perfil,
    required this.construccio,
    required this.llanta,
  });

  factory Mida.fromJson(Json j) => Mida(
    amplada: j['amplada'] as int,
    perfil: j['perfil'] as int,
    construccio: j['construccio'] as String,
    llanta: j['llanta'] as int,
  );

  final int amplada;
  final int perfil;
  final String construccio;
  final int llanta;

  Json toJson() => {
    'amplada': amplada,
    'perfil': perfil,
    'construccio': construccio,
    'llanta': llanta,
  };

  @override
  String toString() => '$amplada/$perfil $construccio$llanta';
}

class Carrega {
  const Carrega({required this.index, required this.kg});

  factory Carrega.fromJson(Json j) =>
      Carrega(index: j['index'] as int, kg: j['kg'] as int);

  final int index;
  final int kg;

  Json toJson() => {'index': index, 'kg': kg};
}

class Velocitat {
  const Velocitat({required this.codi, required this.kmh});

  factory Velocitat.fromJson(Json j) =>
      Velocitat(codi: j['codi'] as String, kmh: j['kmh'] as int);

  final String codi;
  final int kmh;

  Json toJson() => {'codi': codi, 'kmh': kmh};
}

class Dot {
  const Dot({required this.setmana, required this.any, required this.edatAnys});

  factory Dot.fromJson(Json j) => Dot(
    setmana: j['setmana'] as int,
    any: j['any'] as int,
    edatAnys: j['edat_anys'] as int,
  );

  final int setmana;
  final int any;
  final int edatAnys;

  Json toJson() => {'setmana': setmana, 'any': any, 'edat_anys': edatAnys};

  /// Com surt al flanc: 3423 és la setmana 34 de 2023.
  String get codi =>
      '${setmana.toString().padLeft(2, '0')}'
      '${(any % 100).toString().padLeft(2, '0')}';
}

class DadesFlanc {
  const DadesFlanc({
    this.marca,
    this.mida,
    this.carrega,
    this.velocitat,
    this.dot,
    this.extres = const [],
    this.avisos = const [],
  });

  factory DadesFlanc.fromJson(Json j) => DadesFlanc(
    marca: j['marca'] as String?,
    mida: _opcional(j['mida'], Mida.fromJson),
    carrega: _opcional(j['carrega'], Carrega.fromJson),
    velocitat: _opcional(j['velocitat'], Velocitat.fromJson),
    dot: _opcional(j['dot'], Dot.fromJson),
    extres: (j['extres'] as List? ?? const []).cast<String>(),
    avisos: (j['avisos'] as List? ?? const []).cast<String>(),
  );

  final String? marca;
  final Mida? mida;
  final Carrega? carrega;
  final Velocitat? velocitat;
  final Dot? dot;
  final List<String> extres;
  final List<String> avisos;

  Json toJson() => {
    'marca': marca,
    'mida': mida?.toJson(),
    'carrega': carrega?.toJson(),
    'velocitat': velocitat?.toJson(),
    'dot': dot?.toJson(),
    'extres': extres,
    'avisos': avisos,
  };

  /// Una línia neta que les regles tornen a llegir igual. És el que corregeix
  /// el recepcionista quan l'OCR s'equivoca.
  String get textCanonic {
    final carrega = this.carrega;
    final velocitat = this.velocitat;
    return [
      ?marca,
      ?mida?.toString(),
      if (carrega != null && velocitat != null)
        '${carrega.index}${velocitat.codi}',
      ...extres,
      if (dot case final dot?) 'DOT ${dot.codi}',
    ].join(' ');
  }
}

// ---- Nivell 3: profunditat del dibuix ----

enum Zona { interior, centre, exterior }

class Profunditat {
  const Profunditat({this.interior, this.centre, this.exterior});

  factory Profunditat.fromJson(Json j) => Profunditat(
    interior: _decimal(j['interior']),
    centre: _decimal(j['centre']),
    exterior: _decimal(j['exterior']),
  );

  final double? interior;
  final double? centre;
  final double? exterior;

  double? de(Zona zona) => switch (zona) {
    Zona.interior => interior,
    Zona.centre => centre,
    Zona.exterior => exterior,
  };

  bool get buida => interior == null && centre == null && exterior == null;

  double? get minima {
    final valors = [?interior, ?centre, ?exterior];
    return valors.isEmpty ? null : valors.reduce(min);
  }

  Json toJson() => {
    'interior': interior,
    'centre': centre,
    'exterior': exterior,
  };
}

// ---- El vehicle ----

class Origens {
  const Origens({this.flanc, this.profunditat});

  factory Origens.fromJson(Json j) => Origens(
    flanc: _origen(j['flanc']),
    profunditat: _origen(j['profunditat']),
  );

  final Origen? flanc;
  final Origen? profunditat;

  static Origen? _origen(Object? valor) =>
      valor == null ? null : Origen.values.byName(valor as String);

  Json toJson() => {'flanc': flanc?.name, 'profunditat': profunditat?.name};
}

class Pneumatic {
  const Pneumatic({
    this.flanc,
    this.textOcr,
    this.profunditatMm,
    this.origen = const Origens(),
  });

  factory Pneumatic.fromJson(Json j) => Pneumatic(
    flanc: _opcional(j['flanc'], DadesFlanc.fromJson),
    textOcr: j['text_ocr'] as String?,
    profunditatMm: _opcional(j['profunditat_mm'], Profunditat.fromJson),
    origen: _opcional(j['origen'], Origens.fromJson) ?? const Origens(),
  );

  final DadesFlanc? flanc;
  final String? textOcr;
  final Profunditat? profunditatMm;
  final Origens origen;

  Json toJson() => {
    'flanc': flanc?.toJson(),
    'text_ocr': textOcr,
    'profunditat_mm': profunditatMm?.toJson(),
    'origen': origen.toJson(),
  };
}

class Dany {
  const Dany({
    required this.zona,
    required this.tipus,
    this.origen = 'manual',
    this.confianca,
    this.foto,
  });

  factory Dany.fromJson(Json j) => Dany(
    zona: j['zona'] as String,
    tipus: j['tipus'] as String,
    origen: j['origen'] as String,
    confianca: _decimal(j['confianca']),
    foto: j['foto'] as String?,
  );

  final String zona;
  final String tipus;

  /// `manual` o `detector`.
  final String origen;
  final double? confianca;

  /// Camí de la foto al mòbil. Null si encara no n'hi ha.
  final String? foto;

  Json toJson() => {
    'zona': zona,
    'tipus': tipus,
    'origen': origen,
    'confianca': confianca,
    'foto': foto,
  };
}

class Vehicle {
  const Vehicle({
    required this.id,
    required this.matricula,
    this.creat,
    this.actualitzat,
    this.pneumatics = const {},
    this.danys = const [],
  });

  /// Vehicle nou amb un id generat al mòbil: repetir l'enviament no el duplica.
  factory Vehicle.nou(String matricula) =>
      Vehicle(id: _uuidV4(), matricula: normalitzaMatricula(matricula));

  factory Vehicle.fromJson(Json j) => Vehicle(
    id: j['id'] as String,
    matricula: j['matricula'] as String,
    creat: j['creat'] as String?,
    actualitzat: j['actualitzat'] as String?,
    pneumatics: {
      for (final MapEntry(:key, :value)
          in (j['pneumatics'] as Json? ?? const {}).entries)
        Posicio.desDeCodi(key): Pneumatic.fromJson(value as Json),
    },
    danys: [
      for (final d in j['danys'] as List? ?? const []) Dany.fromJson(d as Json),
    ],
  );

  final String id;
  final String matricula;

  /// Dates ISO 8601 que posa el servidor. Es guarden tal com arriben.
  final String? creat;
  final String? actualitzat;
  final Map<Posicio, Pneumatic> pneumatics;
  final List<Dany> danys;

  Json toJson() => {
    'versio_contracte': versioContracte,
    'id': id,
    'matricula': matricula,
    'creat': creat,
    'actualitzat': actualitzat,
    'pneumatics': {
      for (final MapEntry(:key, :value) in pneumatics.entries)
        key.codi: value.toJson(),
    },
    'danys': [for (final d in danys) d.toJson()],
  };
}

String _uuidV4() {
  final aleatori = Random.secure();
  final b = List<int>.generate(16, (_) => aleatori.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-'
      '${h.substring(16, 20)}-${h.substring(20)}';
}

// ---- Nivell 4: l'informe (el calcula el servidor, o el mòbil si va sol) ----

class InformePneumatic {
  const InformePneumatic({
    required this.profunditatMinimaMm,
    required this.estat,
    this.avisos = const [],
  });

  factory InformePneumatic.fromJson(Json j) => InformePneumatic(
    profunditatMinimaMm: _decimal(j['profunditat_minima_mm']),
    estat: Estat.desDeCodi(j['estat'] as String),
    avisos: (j['avisos'] as List).cast<String>(),
  );

  final double? profunditatMinimaMm;
  final Estat estat;
  final List<String> avisos;
}

class Informe {
  const Informe({
    required this.vehicleId,
    required this.matricula,
    required this.estatGeneral,
    required this.pneumatics,
    required this.falten,
    required this.recomanacions,
  });

  factory Informe.fromJson(Json j) => Informe(
    vehicleId: j['vehicle_id'] as String,
    matricula: j['matricula'] as String,
    estatGeneral: Estat.desDeCodi(j['estat_general'] as String),
    pneumatics: {
      for (final MapEntry(:key, :value) in (j['pneumatics'] as Json).entries)
        Posicio.desDeCodi(key): InformePneumatic.fromJson(value as Json),
    },
    falten: [
      for (final c in j['falten'] as List) Posicio.desDeCodi(c as String),
    ],
    recomanacions: (j['recomanacions'] as List).cast<String>(),
  );

  final String vehicleId;
  final String matricula;
  final Estat estatGeneral;
  final Map<Posicio, InformePneumatic> pneumatics;
  final List<Posicio> falten;
  final List<String> recomanacions;
}
