# Pantalles

Tornar a l'[índex](../README.md).

Tot és a `app/lib/pantalles/`, una carpeta per pantalla.

## El recorregut

```
inici ─→ vehicle ─┬─→ roda ─┬─→ linies   (repassar el text del flanc)
  │               │         └─→ moneda   (mesurar el dibuix)
  └─→ info        ├─→ danys ──→ encercla (marcar un desperfecte)
                  └─→ informe
```

| Pantalla | Fitxer | Què fa |
|---|---|---|
| Inici | `inici/pantalla_inici.dart` | Valida la matrícula i llista els vehicles recents |
| Vehicle | `vehicle/pantalla_vehicle.dart` | Les quatre rodes i què falta a cada una |
| Roda | `roda/pantalla_roda.dart`, `pas_flanc.dart` | Pas 1, flanc; pas 2, profunditat |
| Línies | `linies/pantalla_linies.dart` | El dit repassa el text corbat del flanc |
| Moneda | `moneda/pantalla_moneda.dart` | Ensenya la mesura i deixa ajustar els punts |
| Danys | `danys/pantalla_danys.dart` | Vídeo de 360° i llista de danys |
| Encercla | `danys/pantalla_encercla.dart` | Rodejar el desperfecte en una foto |
| Informe | `informe/pantalla_informe.dart` | Resultat, PDF i JSON |
| Informació | `info/pantalla_info.dart` | Què és l'app i qui l'ha feta |

## Controladors

La lògica va en un `ChangeNotifier` que es prova sense càmera.

| Controlador | De què s'ocupa |
|---|---|
| `ControladorRoda` | Fotos, votació, caselles del flanc, profunditats, d'on ve cada dada i desar |
| `ControladorLinies` | El traç del dit i el gruix de l'àrea pintada |
| `ControladorMoneda` | Punts de la vora i de la goma, resultat i avisos |
| `ControladorVolta` | Progrés, cancel·lació i desar els danys del vídeo |

`Voltes` (`danys/voltes.dart`) guarda un `ControladorVolta` per vehicle. Viu més que la pantalla, i per això es poden fer les rodes mentre es mira el vídeo. El mòbil només en mira un alhora.

## Navegació i progrés

- `core/progres.dart` defineix els passos (`Pas`) i quan una roda és feta: té la mida **i** el dibuix.
- `widgets/rail_progres.dart` és el camí de cercles de dalt. En tocar-ne un, la pantalla es tanca tornant aquell `Pas`, i `PantallaVehicle` obre el destí.
- La roda es desa amb el botó o en saltar de pas si ha canviat.

## Widgets i estil

`widgets/` té les peces comunes (capçalera, botó d'acció, foto ampliable, títol, avís d'error). Els colors, les lletres i l'aspecte de cada estat són a `core/tema.dart`. Cada estat porta color, icona i paraula, perquè es llegeixi amb sol i amb daltonisme.

## Compte: l'easter egg i `Text`

Tocar cinc cops el logotip de la HackEPS converteix els textos en *lorem ipsum* (`widgets/easter_egg.dart`, `core/lorem.dart`). Per fer-ho, les pantalles importen `material.dart' hide Text` i fan servir el `Text` d'`easter_egg.dart`.

En una pantalla nova, feu el mateix import. Per als textos que no són un `Text` (etiquetes de camps, sufixos), feu servir `textEgg(context, ...)`. El PDF no canvia mai.
