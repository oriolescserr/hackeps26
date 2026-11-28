// L'informe en PDF per al client: una secció per roda i una per als danys, cadascuna
// amb les fotos que s'han fet servir. Rep les dades i els bytes ja llegits i torna el
// PDF: no toca fitxers ni xarxa (dades/recursos_informe.dart ho llegeix tot).

import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../contracte/model.dart';
import '../core/format.dart';
import '../core/tema.dart';

/// Les fotos de l'informe, ja reduïdes a una mida raonable per al PDF.
class FotosInforme {
  const FotosInforme({
    this.flanc = const {},
    this.moneda = const {},
    this.danys = const [],
  });

  /// Les fotos del flanc de cada roda.
  final Map<Posicio, List<Uint8List>> flanc;

  /// La foto de la moneda de cada zona mesurada, amb el cercle i la goma dibuixats.
  final Map<Posicio, Map<Zona, Uint8List>> moneda;

  /// En el mateix ordre que `vehicle.danys`; null si la foto no hi és.
  final List<Uint8List?> danys;
}

/// Fira Sans Condensed (assets/fonts) i el logotip.
class RecursosPdf {
  const RecursosPdf({
    required this.normal,
    required this.mitjana,
    required this.negreta,
    required this.extra,
    required this.logo,
  });

  final ByteData normal, mitjana, negreta, extra;

  /// El logotip té lletres blanques: va sempre sobre la banda de carbó.
  final Uint8List logo;
}

const _tinta = PdfColor.fromInt(0xFF36373A);
const _groc = PdfColor.fromInt(0xFFF6D000);
const _secundari = PdfColor.fromInt(0xFF646569);
const _linia = PdfColor.fromInt(0xFFD5D8DE);
const _fons = PdfColor.fromInt(0xFFF5F6F6);

PdfColor _color(int argb) => PdfColor.fromInt(argb);

String nomZona(Zona zona) => switch (zona) {
  Zona.interior => 'Interior',
  Zona.centre => 'Centre',
  Zona.exterior => 'Exterior',
};

Future<Uint8List> informePdf({
  required Vehicle vehicle,
  required Informe informe,
  required FotosInforme fotos,
  required RecursosPdf recursos,
  required DateTime data,
}) async {
  final normal = pw.Font.ttf(recursos.normal);
  final negreta = pw.Font.ttf(recursos.negreta);
  final extra = pw.Font.ttf(recursos.extra);
  final mitjana = pw.Font.ttf(recursos.mitjana);
  final doc = pw.Document(
    title: 'Informe ${formataMatricula(vehicle.matricula)}',
    author: 'Rodi Motor Services',
    theme: pw.ThemeData.withFont(base: normal, bold: negreta),
  );
  final logo = pw.MemoryImage(recursos.logo);
  final dataText =
      '${data.day.toString().padLeft(2, '0')}/'
      '${data.month.toString().padLeft(2, '0')}/${data.year}';

  pw.Widget xip(Estat estat) {
    final a = aspecte(estat);
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: pw.BoxDecoration(
        color: _color(a.fons.toARGB32()),
        borderRadius: pw.BorderRadius.circular(9),
      ),
      child: pw.Text(
        a.paraula.toUpperCase(),
        style: pw.TextStyle(
          font: negreta,
          fontSize: 9,
          color: _color(a.text.toARGB32()),
        ),
      ),
    );
  }

  pw.Widget titolSeccio(String text) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 18, bottom: 8),
    child: pw.Text(
      text.toUpperCase(),
      style: pw.TextStyle(font: negreta, fontSize: 11, letterSpacing: .6),
    ),
  );

  pw.Widget foto(
    Uint8List bytes,
    String peu, {
    double ample = 160,
    pw.BoxFit ajust = pw.BoxFit.cover,
  }) => pw.Container(
    width: ample,
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Container(
          color: _tinta,
          child: pw.Image(
            pw.MemoryImage(bytes),
            width: ample,
            height: ample * .75,
            fit: ajust,
          ),
        ),
        pw.SizedBox(height: 3),
        pw.Text(peu, style: const pw.TextStyle(fontSize: 9, color: _secundari)),
      ],
    ),
  );

  pw.Widget fila(String nom, String? valor, {String falta = 'No llegit'}) =>
      pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.SizedBox(
              width: 70,
              child: pw.Text(
                nom,
                style: const pw.TextStyle(fontSize: 10, color: _secundari),
              ),
            ),
            pw.Expanded(
              child: pw.Text(
                valor ?? falta,
                style: pw.TextStyle(
                  font: valor == null ? normal : mitjana,
                  fontSize: 10,
                  color: valor == null ? _secundari : _tinta,
                ),
              ),
            ),
          ],
        ),
      );

  pw.Widget roda(Posicio posicio) {
    final p = vehicle.pneumatics[posicio];
    final ip = informe.pneumatics[posicio];
    final flanc = p?.flanc;
    final prof = p?.profunditatMm;
    final perMoneda = fotos.moneda[posicio] ?? const {};
    final fotosRoda = [
      for (final (i, f) in (fotos.flanc[posicio] ?? const []).indexed)
        foto(f, 'Flanc, foto ${i + 1}'),
      for (final zona in Zona.values)
        if (perMoneda[zona] case final f?)
          foto(
            f,
            'Moneda · ${nomZona(zona).toLowerCase()}',
            ajust: pw.BoxFit.contain,
          ),
    ];
    final mm = ip?.profunditatMinimaMm;
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 10),
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _linia),
        borderRadius: pw.BorderRadius.circular(6),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Expanded(
                child: pw.Text(
                  posicio.nom,
                  style: pw.TextStyle(font: negreta, fontSize: 14),
                ),
              ),
              if (mm != null)
                pw.Padding(
                  padding: const pw.EdgeInsets.only(right: 8),
                  child: pw.Text(
                    '${formataMm(mm)} mm',
                    style: pw.TextStyle(font: extra, fontSize: 16),
                  ),
                ),
              xip(ip?.estat ?? Estat.senseDades),
            ],
          ),
          pw.SizedBox(height: 8),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'DIBUIX',
                      style: pw.TextStyle(font: negreta, fontSize: 9),
                    ),
                    for (final zona in Zona.values)
                      fila(nomZona(zona), switch (prof?.de(zona)) {
                        final v? => '${formataMm(v)} mm',
                        null => null,
                      }, falta: 'Sense mesura'),
                    pw.Text(
                      switch (p?.origen.profunditat) {
                        Origen.foto => 'Mesurat amb moneda a la foto',
                        Origen.manual => 'Mesurat a mà',
                        _ => '',
                      },
                      style: const pw.TextStyle(fontSize: 9, color: _secundari),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(width: 16),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'FLANC',
                      style: pw.TextStyle(font: negreta, fontSize: 9),
                    ),
                    fila('Mida', flanc?.mida?.toString()),
                    fila('Càrrega', switch (flanc?.carrega) {
                      final c? => '${c.index} (${c.kg} kg)',
                      null => null,
                    }),
                    fila('Velocitat', switch (flanc?.velocitat) {
                      final v? => '${v.codi} (${v.kmh} km/h)',
                      null => null,
                    }),
                    fila('Fabricació', switch (flanc?.dot) {
                      final d? => 'Setmana ${d.setmana} de ${d.any}',
                      null => null,
                    }),
                    fila('Marca', flanc?.marca),
                  ],
                ),
              ),
            ],
          ),
          if (ip != null && ip.avisos.isNotEmpty) ...[
            pw.SizedBox(height: 6),
            for (final avis in ip.avisos)
              pw.Text('· $avis', style: const pw.TextStyle(fontSize: 10)),
          ],
          if (fotosRoda.isNotEmpty) ...[
            pw.SizedBox(height: 10),
            pw.Wrap(spacing: 10, runSpacing: 10, children: fotosRoda),
          ],
        ],
      ),
    );
  }

  /// La foto del dany amb les paraules del recepcionista a sobre.
  pw.Widget dany(Dany d, Uint8List? bytes) {
    final text = pw.Text(
      '${d.tipus} · ${d.zona}',
      style: pw.TextStyle(font: negreta, fontSize: 12, color: PdfColors.white),
    );
    final banda = pw.Container(
      color: _tinta,
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: text,
    );
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 10),
      child: bytes == null
          ? pw.Container(
              width: 300,
              decoration: pw.BoxDecoration(
                borderRadius: pw.BorderRadius.circular(6),
              ),
              child: banda,
            )
          : pw.ClipRRect(
              horizontalRadius: 6,
              verticalRadius: 6,
              child: pw.SizedBox(
                width: 300,
                height: 225,
                child: pw.Stack(
                  children: [
                    pw.Positioned.fill(
                      child: pw.Image(
                        pw.MemoryImage(bytes),
                        fit: pw.BoxFit.cover,
                      ),
                    ),
                    pw.Positioned(left: 0, right: 0, bottom: 0, child: banda),
                  ],
                ),
              ),
            ),
    );
  }

  doc.addPage(
    pw.MultiPage(
      pageTheme: const pw.PageTheme(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.only(bottom: 30),
      ),
      header: (context) => context.pageNumber == 1
          ? pw.SizedBox()
          : pw.Padding(padding: const pw.EdgeInsets.only(top: 30)),
      footer: (context) => _marge(
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Rodi Motor Services · Revisió d\'entrada',
              style: const pw.TextStyle(fontSize: 8, color: _secundari),
            ),
            pw.Text(
              '${context.pageNumber} / ${context.pagesCount}',
              style: const pw.TextStyle(fontSize: 8, color: _secundari),
            ),
          ],
        ),
      ),
      build: (context) => [
        // La banda de carbó, de vora a vora, amb el logotip.
        pw.Container(
          color: _tinta,
          padding: const pw.EdgeInsets.fromLTRB(36, 22, 36, 18),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Image(logo, height: 20),
              pw.Spacer(),
              pw.Text(
                dataText,
                style: pw.TextStyle(
                  font: negreta,
                  fontSize: 11,
                  color: PdfColors.white,
                ),
              ),
            ],
          ),
        ),
        pw.Container(height: 6, color: _groc),
        pw.SizedBox(height: 18),
        ...[
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'INFORME DE REVISIÓ',
                      style: pw.TextStyle(
                        font: negreta,
                        fontSize: 10,
                        color: _secundari,
                        letterSpacing: .6,
                      ),
                    ),
                    pw.Text(
                      formataMatricula(vehicle.matricula),
                      style: pw.TextStyle(font: extra, fontSize: 30),
                    ),
                  ],
                ),
              ),
              xip(informe.estatGeneral),
            ],
          ),
          titolSeccio('Pneumàtics'),
          // Només les rodes fetes; les que falten es diuen a les recomanacions.
          for (final p in Posicio.values)
            if (informe.pneumatics.containsKey(p)) roda(p),
          if (informe.pneumatics.isEmpty)
            pw.Text(
              "Encara no s'ha fet cap roda.",
              style: const pw.TextStyle(color: _secundari),
            ),
          titolSeccio('Danys de la carrosseria'),
          if (vehicle.danys.isEmpty)
            pw.Text(
              'Cap dany anotat.',
              style: const pw.TextStyle(color: _secundari),
            )
          else
            pw.Wrap(
              spacing: 12,
              children: [
                for (final (i, d) in vehicle.danys.indexed)
                  dany(d, i < fotos.danys.length ? fotos.danys[i] : null),
              ],
            ),
          titolSeccio('Recomanacions'),
          for (final r in informe.recomanacions)
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 4),
              child: pw.Text('· $r', style: const pw.TextStyle(fontSize: 11)),
            ),
          if (informe.falten.isNotEmpty)
            pw.Text(
              'Falten: ${informe.falten.map((p) => p.nom.toLowerCase()).join(', ')}.',
              style: const pw.TextStyle(fontSize: 10, color: _secundari),
            ),
          pw.SizedBox(height: 10),
          pw.Container(
            padding: const pw.EdgeInsets.all(8),
            color: _fons,
            child: pw.Text(
              'El mínim legal de dibuix és 1,6 mm. Les fotos de la moneda '
              'mostren el cercle ajustat (groc) i la línia de la goma (taronja).',
              style: const pw.TextStyle(fontSize: 9, color: _secundari),
            ),
          ),
        ].map(_marge),
      ],
    ),
  );
  return doc.save();
}

/// El marge de la pàgina, fora de la banda del logotip que va de vora a vora.
pw.Widget _marge(pw.Widget fill) => pw.Padding(
  padding: const pw.EdgeInsets.symmetric(horizontal: 36),
  child: fill,
);
