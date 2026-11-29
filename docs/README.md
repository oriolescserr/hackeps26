# Documentació de Rodi Vision

Tornar al [README principal](../README.md).

## Per on començar

| Si voleu... | Llegiu |
|---|---|
| Compilar l'app i posar-la al mòbil | [Instal·lació](Instalacio.md) |
| Entendre com encaixa tot | [Arquitectura](arquitectura.md) |
| Veure com hem anat millorant l'encert | [Estratègies](estrategies.md) |
| Saber com ho provem | [Qualitat i proves](qualitat.md) |
| Canviar codi: ordres, convencions i receptes | [Guia de desenvolupament](desenvolupament.md) |

## Com funciona cada part

| Part | Què explica |
|---|---|
| [Pantalles](parts/pantalles.md) | El recorregut de la revisió, els controladors i els widgets |
| [Flanc](parts/flanc.md) | De la foto del lateral del pneumàtic a la mida, els índexs i el DOT |
| [Profunditat](parts/profunditat.md) | Mesurar el dibuix amb una moneda |
| [Danys](parts/danys.md) | La volta de 360° i els danys fets a mà |
| [Informe](parts/informe.md) | El semàfor, les recomanacions, el PDF i el JSON |
| [Dades](parts/dades.md) | El model, les taules i què es desa al mòbil |
| [Script de correcció](parts/script.md) | La versió en Python per als jutges |

## Documents al costat del codi

- [Contracte](../contracte/README.md): el JSON i els casos que comparteixen l'app i el script.
- [App Flutter](../app/README.md): les carpetes de `app/lib/`.
- [Models ONNX](../app/assets/models/README.md): quins calen i d'on surten.

## Mantenir aquesta documentació

Cada document explica el recorregut i el perquè; els detalls són al codi. Si un canvi modifica un recorregut, un fitxer o un llindar que surt aquí, actualitzeu el document en el mateix canvi.
