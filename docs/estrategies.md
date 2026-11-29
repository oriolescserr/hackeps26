# Com hem millorat els resultats

Tornar a l'[índex](README.md).

Cap model ni cap OCR no ha estat prou bo tal com surt de la capsa. Aquí hi ha el que hem posat al voltant de cada un.

## Local i assistit: per què l'usuari hi participa

Tot s'executa al mòbil. Un model local té menys potència que un de gran al núvol, i per això li posem les coses fàcils: la persona fa en un gest el que a la màquina li costa, i la màquina fa la resta.

| La persona | L'app |
|---|---|
| Passa el dit per sobre del text del flanc | El redreça, el llegeix, el vota i n'omple les caselles |
| Toca la mida bona quan hi ha una xifra dubtosa | Calcula quines mides són possibles |
| Posa la moneda i, si cal, ajusta els punts | Troba la moneda i la goma i calcula els mil·límetres |
| Repassa la llista de danys | Mira el vídeo i proposa els danys amb la foto |

A canvi, no hi ha cost d'API, funciona sense cobertura i les fotos del client no surten del telèfon.

## Llegir goma negra sobre goma negra

El text del flanc va en relleu, sense color i seguint un cercle.

| Problema | El que fem |
|---|---|
| El text és corbat | El dit repassa la línia, s'hi ajusta un arc i la franja es redreça (de polar a cartesià). A les proves, és el que permet a ML Kit veure la mida |
| El dit tremola i comença tard | Corba ajustada per mínims quadrats, una mica més llarga que el traç |
| El dit no va pel mig de les lletres | Tres alçades de franja |
| ML Kit llegeix diferent cada mida | Tres escales, i cada una també girada 180°: **18 lectures per línia** |
| Normalitzar la franja empitjora ML Kit | A la franja no es toca el contrast |
| Poc contrast a la foto sencera | Histograma igualat, versió invertida i tres girs |
| Cada lectura s'equivoca en una cosa diferent | **Votació camp a camp** entre fotos i versions; una foto val un vot per valor |
| L'OCR confon `S`/5/6, `G`/6/5, `B`/8/6 | Es generen totes les mides possibles, es prioritzen les habituals i es tria amb un toc |
| No s'ha llegit la llanta | Es proposen les mides habituals amb l'amplada i el perfil llegits |
| Marca mal llegida | Tolerància d'una o dues lletres (Levenshtein) i deducció pel nom del model |
| L'OCR posa lletres on van xifres | Només es corregeixen on la sintaxi del flanc espera una xifra |

## Mesurar mil·límetres amb una moneda

| Problema | El que fem |
|---|---|
| La goma tapa part de la moneda | Es reconstrueix el cercle sencer a partir de l'arc visible |
| Reflexos i relleu a la vora | RANSAC per triar els punts que fan cercle, amb precisió de subpíxel |
| La moneda surt inclinada | Ajust d'una el·lipse i redreçat abans de mesurar |
| Un oval que no és la moneda (el forat de la llanta) | S'exigeix l'anell daurat de l'euro i la proporció entre les seves dues vores |
| Una sola passada és fràgil | Diverses resolucions i contrastos: només val el que es repeteix |
| Un número equivocat és pitjor que cap | Controls d'error, rang i mida; si fallen, es marca a mà |

## Menys falsos positius als danys

El model de danys marca molts reflexos, vidres i emblemes. Cada filtre n'elimina una família.

| Filtre | Què descarta |
|---|---|
| Llindar per classe | Un vidre trencat demana 0,9 de confiança; un llum, 0,6; la resta, 0,1 |
| Persistència | El que només surt en un fotograma; si és feble, en calen tres |
| Moviment | Els reflexos, que no es mouen amb la peça |
| Segon model, de peces | El que no és sobre cap peça del cotxe |
| Coherència | Un vidre trencat sobre la xapa, o una ratllada sobre un far |
| Fusió | El mateix dany vist en dues passades |

En un vídeo de prova al mòbil, de 72 rastres inicials en queden 5 danys: 49 cauen per persistència, 10 per reflex i 7 perquè no se situen en cap peça possible.

## Fer-ho cabre al mòbil

| Decisió | Motiu |
|---|---|
| Models quantitzats | Perquè corrin al telèfon, sense servidor |
| Dos fils d'inferència | Al mòbil de proves (A142), 567 ms per passada; amb quatre fils, 677 ms |
| Dos retalls quadrats i no el fotograma sencer | El tercer no hi cabia de temps |
| Preparar el fotograma següent mentre el model treballa | No esperar entre passos |
| Processar píxels en un altre fil (`Isolate`) | La pantalla no s'encalla |
| El vídeo es mira en segon pla | El recepcionista fa les rodes mentrestant |

## El que hem provat i canviat

| Abans | Ara | Per què |
|---|---|---|
| Servidor, API i base de dades | Tot al mòbil | Funciona sense cobertura, sense cost d'API i les fotos no surten del telèfon |
| Marcar tres punts per redreçar el text | Passar-hi el dit | Més ràpid i segueix millor la corba |
| Lectura automàtica del flanc | Descartada | El DOT sortia poc fiable |

## La regla de fons

L'automatisme proposa i la persona decideix: tot es pot corregir, i el que s'ha escrit a mà no es trepitja mai.
