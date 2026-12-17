# Aufbau einer Animationsdatei

Jede Animation liegt in einem eigenen Ordner unter `animations/`:

```
animations/beam_me_up/
├── beam_me_up.txt    Pixel und Ablauf, die einzige Quelle
├── beam_me_up.gif    Vorschau, wird aus der .txt erzeugt
└── notes.md          Wünsche und Entscheidungen zu dieser Animation
```

Die `.txt` ist eine reine Textdatei. Zeilen mit `#` am Anfang und leere Zeilen
werden übergangen.

## Kopf

```
name    Beam Me Up
width   54
source  Motion Lab 41, Entwurf 01
```

| Zeile    | Bedeutung                                                     |
|----------|---------------------------------------------------------------|
| `name`   | Name der Animation wie in `catalog.txt`                       |
| `width`  | Breite in Pixeln, also Terminalspalten; jede Pixelzeile ist so lang |
| `source` | woher die Animation stammt, nur zur Information                |

## Farben

Jedes Zeichen in einer Pixelzeile ist eine Farbe. Die Grundfarben gelten für
alle Animationen:

| Zeichen | Farbe     | Bedeutung                       |
|---------|-----------|---------------------------------|
| `0`     | –         | leer, der Hintergrund des Terminals |
| `1`     | `#8308FF` | Violett, Umriss                 |
| `2`     | `#FF0883` | Pink, Körper                    |
| `3`     | `#0D1926` | Pupille, fast schwarz           |
| `4`     | `#B4E1FD` | Augenweiß                       |
| `5`     | `#000000` | Schwarz, Sonnenbrille           |
| `6`     | `#FF8308` | Orange                          |
| `7`     | `#08FF83` | Mint                            |
| `8`     | `#0883FF` | Blau                            |
| `9`     | `#83FF08` | Hellgrün                        |
| `a`     | `#FF8E1E` | Hellorange                      |
| `b`     | `#424242` | Grau                            |
| `c`     | `#363636` | Dunkelgrau                      |

Weitere Farben legt eine Animation selbst fest, mit den Zeichen `d` bis `z`:

```
color d #FFFFFF
```

## Bilder

Jedes Bild beginnt mit `frame` und der Anzeigedauer in Millisekunden. Darunter
folgen genau 8 Pixelzeilen. Im Terminal werden immer zwei Pixelzeilen zu einer
Terminalzeile, die Animation ist also 4 Terminalzeilen hoch.

```
frame 600
0011111100
0112222110
1222222221
1243224321
1222222221
0122222210
1121221211
1201201021
```

Ein Bild, das schon einmal vorkam, wird nicht noch einmal ausgeschrieben.
`frame 900 = 1` heißt: Bild 1 noch einmal zeigen, diesmal 900 ms lang. Die
Zahl zählt alle Bilder der Datei von oben, ab 1.

## Zeichen im Bild

Ziffern oder Zeichen, die über das Bild geschrieben werden, zum Beispiel die
binäre Scanline:

```
text 0 1 7 0101101010
```

Das heißt: ab Spalte 0, in Terminalzeile 1 (0 bis 3), in Farbe `7`, den Text
`0101101010`. Eine `text`-Zeile gehört zu dem Bild, unter dem sie steht.

## Regeln

- höchstens 4 Terminalzeilen, also genau 8 Pixelzeilen je Bild
- alle Pixelzeilen einer Datei sind gleich lang, so lang wie `width`
- Dauer in Millisekunden, in Schritten von 10
- die Datei beschreibt einen Durchlauf; ob und wie oft er wiederholt wird,
  entscheidet das Script, das TAKO zeigt
