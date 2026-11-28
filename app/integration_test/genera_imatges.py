"""Incrusta les imatges d'una carpeta dins integration_test/imatges.g.dart.

    python3 integration_test/genera_imatges.py <carpeta>

El fitxer generat no es puja al repositori (pot contenir fotos de Rodi).
"""

import base64
import pathlib
import sys

carpeta = pathlib.Path(sys.argv[1])
fitxers = sorted(p for p in carpeta.iterdir() if p.suffix.lower() in {".jpg", ".jpeg", ".png"})
linies = ["// Generat per genera_imatges.py. No l'editeu ni el pugeu.", "", "const imatges = <String, String>{"]
for f in fitxers:
    linies.append(f"  '{f.name}': '{base64.b64encode(f.read_bytes()).decode()}',")
linies.append("};")
desti = pathlib.Path(__file__).with_name("imatges.g.dart")
desti.write_text("\n".join(linies) + "\n")
print(f"{len(fitxers)} imatges → {desti}")
