import 'package:flutter/material.dart' hide Text;

import '../../core/tema.dart';
import '../../widgets/barra_rodi.dart';
import '../../widgets/easter_egg.dart'; // Easter egg

/// La mateixa versió que `pubspec.yaml`.
const versio = 'v1.0.0';

/// Què és l'app, qui l'ha feta i per a quin repte.
class PantallaInfo extends StatelessWidget {
  const PantallaInfo({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const BarraRodi(),
    body: ListView(
      // El marge de baix deixa respirar la versió per sobre de la barra del mòbil.
      padding: EdgeInsets.fromLTRB(
        18,
        18,
        18,
        56 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        const Text(
          'Rodi Vision',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            height: 1.1,
          ),
        ),
        const Text(
          "La revisió d'entrada del vehicle, feta amb el mòbil.",
          style: TextStyle(
            fontFamily: fontSistema,
            color: ColorsRodi.secundari,
          ),
        ),
        ..._apartat('QUÈ FA', const [
          '• Llegeix el flanc del pneumàtic amb una foto.',
          '• Apunta la profunditat del dibuix, a mà o amb una moneda.',
          '• Recull els danys del cotxe.',
          '• Crea un informe en PDF per al client.',
        ]),
        ..._apartat('EL REPTE', const [
          'Proposat per Rodi Motor Services a la HackEPS 2026: revisar '
              "l'entrada d'un vehicle en menys de 3 minuts.",
          'Organitza: LleidaHack.',
        ]),
        ..._apartat("L'EQUIP LOREM IPSUM", const [
          'Oriol Escolà\nAlbert Mas\nMarc Nicolas',
          "Estudiants de la Universitat de Lleida, Campus d'Igualada.",
        ]),
        ..._apartat('LES TEVES DADES', const [
          'Es queden en aquest mòbil: no hi ha servidor ni cal connexió. '
              "Els vehicles s'esborren al cap d'un any.",
        ]),
        ..._apartat('FET AMB', const [
          'Flutter i ML Kit (Google). Lletra Fira Sans Condensed (SIL OFL).',
        ]),
        const SizedBox(height: 28),
        // Easter egg: cinc tocs seguits al logotip, lorem ipsum.
        Center(
          child: GestureDetector(
            onTap: () => easterEgg.toc(DateTime.now()),
            child: Image.asset(
              'assets/logo-hackeps.png',
              width: 220,
              semanticLabel: 'HackEPS, 10a edició',
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          versio,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: fontSistema,
            color: ColorsRodi.secundari,
          ),
        ),
      ],
    ),
  );

  List<Widget> _apartat(String titol, List<String> linies) => [
    const SizedBox(height: 20),
    Text(
      titol,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.6,
      ),
    ),
    for (final linia in linies)
      Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(
          linia,
          style: const TextStyle(fontFamily: fontSistema, fontSize: 14),
        ),
      ),
  ];
}
