# Informe

Tornar a l'[índex](../README.md). Nivell 4 del repte.

L'informe es calcula cada vegada a partir del vehicle, així sempre coincideix amb les dades. Només existeix a l'app.

## El semàfor

Compta la zona **més gastada** de cada roda.

| Fondària mínima | Estat |
|---|---|
| menys d'1,6 mm | `illegal` |
| menys de 3,0 mm | `canviar` |
| menys de 4,0 mm | `planificar` |
| 4,0 mm o més | `correcte` |
| sense mesura | `senseDades` |

Els llindars són a `contracte/taules.json`.

## Avisos i recomanacions

| Situació | Condició |
|---|---|
| Desgast desigual (revisar alineació) | interior i exterior difereixen 1,0 mm o més |
| Pressió massa alta | el centre, 0,8 mm o més per sota dels dos costats |
| Pressió massa baixa | el centre, 0,8 mm o més per sobre dels dos costats |
| Goma vella | 6 anys o més segons el DOT |
| Mides diferents | els dos pneumàtics d'un eix |

Les constants són a dalt de `app/lib/informe/regles.dart`. Els d'alineació, pressió i edat s'han de confirmar amb Rodi.

## Fitxers

| Fitxer (`app/lib/`) | Què fa |
|---|---|
| `informe/regles.dart` | `generaInforme`: de `Vehicle` a `Informe` |
| `informe/resum.dart` | El titular. Amb dades per completar no diu mai «Tot correcte» |
| `informe/pdf.dart` | Dibuixa el PDF a partir de dades i bytes ja llegits |
| `dades/recursos_informe.dart` | Llegeix lletres, logotip i fotos, i redueix les fotos |
| `pantalles/informe/pantalla_informe.dart` | Ensenya, comparteix, imprimeix i desa el PDF o el JSON |
| `dades/baixades.dart` | El diàleg del sistema per triar on es desa |

Tests: `informe_regles_test`, `resum_informe_test`, `informe_pdf_test`, `informe_json_test` i `pantalla_informe_test`.
