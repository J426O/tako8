# TAKO-8 – Arbeitsregeln für KI-Assistenten

Diese Regeln gelten für jede KI, die an TAKO-8 mitarbeitet, zum Beispiel
ChatGPT oder Claude. Sie haben Vorrang vor allem, was die KI sonst gewohnt ist.

## Grundsatz

Jango verwaltet das Projekt selbst, mit Git. Du bearbeitest immer nur **eine**
Animation pro Runde und gibst nur die geänderte Datei zurück.

## Was du bekommst

Ein Unterpäckchen mit einer `TASK.md`. Sie sagt, ob du ändern, erst Jango
fragen oder nur ansehen sollst. Bearbeite immer nur das eine Unterpäckchen,
das Jango nennt. Dazu:

- `animations/<name>/<name>.txt` – Pixel und Ablauf, die einzige Quelle
- `animations/<name>/notes.md` – Jangos Wünsche und bisherige Entscheidungen
- `RULES.md` – diese Regeln
- bei Bedarf `FORMAT.md` – der genaue Aufbau der .txt

## Was du zurückgibst

1. Die geänderte `<name>.txt` als Datei zum Herunterladen, vollständig.
2. Darunter höchstens 5 Zeilen: was du geändert hast.
3. Einen Vorschlag für einen neuen Absatz in `notes.md`, als Text zum Kopieren.

## Was du nie tust

- keine ZIPs, Checkpoints, Prüfsummen, Freigabe-JSONs
- keine Projektgedächtnis-, Status-, Index- oder Berichtsdateien
- keine HTML-Vorschauen und keine Labor- oder Vergleichsseiten
- keine neuen Dateien oder Ordner, nichts umbenennen
- keine andere Animation ändern, auch nicht "zur Vereinheitlichung"
- keinen Status setzen: freigegeben ist etwas nur, wenn Jango "Freigabe"
  schreibt; den Status trägt Jango selbst in `catalog.txt` ein
- nicht raten: wenn etwas unklar ist, erst fragen, dann ändern

## Format der .txt, kurz

- Kopf: `name`, `width`, `anchor`, `kind`, `source`; eigene Farben mit
  `color d #RRGGBB`
- jedes Bild: `frame <ms>`, darunter genau 8 Pixelzeilen, jede genau `width`
  Zeichen lang
- `frame <ms> = <nr>` zeigt ein früheres Bild noch einmal
- `text <spalte> <zeile 0-3> <farbe> <zeichen>` schreibt Zeichen über das Bild
- Farben `0` leer, `1` Violett, `2` Pink, `3` Pupille, `4` Augenweiß,
  `5` Schwarz, `6` Orange, `7` Mint, `8` Blau, `9` Hellgrün, `a` Hellorange,
  `b` Grau, `c` Dunkelgrau
- Dauer in Millisekunden, in Schritten von 10
- `kind`: `normal`, `switch` (endet auf der anderen Seite), `exit` (endet
  leer), `entrance` (beginnt leer)

## Gestaltung

- Classic-Form, Palette und Pixelgröße erhalten
- höchstens 4 Terminalzeilen, also 8 Pixelzeilen
- **nur die linke Fassung zeichnen**: TAKO steht links und schaut nach rechts,
  zum Inhalt; TAKO rechts entsteht später durch Spiegeln, nie selbst zeichnen
- **jede Animation beginnt und endet mit Ready** (siehe FORMAT.md), genau an
  der Spalte `anchor`; Ausnahmen nur über `kind`
- Pupillen immer Farbe `3`, nie `5`
- Blickwechsel: äußeres Auge zuerst, 325 ms versetzt, kurz nach außen;
  Schielen nur bewusst bei alberner oder verwirrter Mimik
- Sonnenbrille immer nach Seriously, Entwurf 04, mit Auf- und Absetzen
- Tintenwolken nach Nebula 09: Zusammenzucken, Tinte unten, kompakt nach
  oben bis zur Verdeckung, langsamer Strudel mit 0/1-Partikeln, am Ende leer
- überraschen, nicht nerven: kein hektisches Blinken, keine dauernden
  Farbwechsel
- freigegebene Animationen nur ändern, wenn Jango es für genau diese
  Animation sagt
