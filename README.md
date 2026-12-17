# TAKO-8 – Eight Arms. Zero Fear.

TAKO-8 ist das Maskottchen für Jangos Script-Sammlung unter Linux Mint: eine
kleine Cyberpunk-Krake, 10 × 8 Pixel groß, die im Terminal in genau vier Zeilen
lebt. Dieses Repository enthält alle Animationen von TAKO und die Werkzeuge,
um sie anzusehen und zu speichern.

## Was wo liegt

```
tako8/
├── README.md            diese Datei
├── RULES.md             Arbeitsregeln für KI-Assistenten (ChatGPT, Claude)
├── FORMAT.md            Aufbau einer Animationsdatei
├── catalog.txt          alle Animationen mit Status, eine Zeile je Animation
├── packages.md          Arbeitsliste: kleine Päckchen, je eine Animation
├── tako8_changelog.txt  was sich wann geändert hat
├── animations/
│   └── <name>/
│       ├── <name>.txt    Pixel und Ablauf, die einzige Quelle
│       ├── <name>.gif    Vorschau zum schnellen Anschauen, wird erzeugt
│       └── notes.md      Wünsche und Entscheidungen zu dieser Animation
└── tools/
    ├── tako_playground.sh  alle Animationen durchsehen und abnehmen
    ├── tako_render.sh      abspielen im Terminal und GIF erzeugen
    ├── tako_save.sh        prüfen, speichern und nach GitHub hochladen
    ├── tako_package.sh     Päckchen für ChatGPT schnüren und Ergebnisse übernehmen
    └── tako_common.sh      gemeinsamer Code der Werkzeuge
```

Die `.txt` ist die einzige Quelle. Das GIF ist nur eine Vorschau und wird aus
der `.txt` erzeugt; im Terminal läuft TAKO später genau so wie im GIF.

TAKO steht links und schaut nach rechts, zum Inhalt, oder rechts und schaut
nach links. Gezeichnet wird nur die linke Fassung, die rechte entsteht durch
Spiegeln. Jede Animation beginnt und endet mit demselben Ruhebild Ready, so
lassen sie sich aneinanderreihen. Einzelheiten stehen in FORMAT.md.

## Einmal einrichten

```bash
sudo apt install git gh imagemagick
gh auth login                      # GitHub.com, HTTPS, im Browser anmelden
gh repo clone J426O/tako8 ~/tako8
cd ~/tako8
```

## Im Alltag

```bash
./tools/tako_playground.sh                 # alle Animationen durchsehen und abnehmen
./tools/tako_render.sh beam_me_up          # im Terminal abspielen und GIF erzeugen
./tools/tako_render.sh --nur-gif beam_me_up
./tools/tako_render.sh --pruefen           # alle Animationen auf Fehler prüfen
./tools/tako_save.sh "Beam Me Up freigegeben"
./tools/tako_save.sh --stand               # was ist geändert, was wurde gespeichert
./tools/tako_save.sh --holen               # neuesten Stand von GitHub holen
```

`tako_save.sh` prüft vor dem Speichern alle Animationen und erzeugt veraltete
GIFs selbst neu.

## Durchsehen im Playground

`./tools/tako_playground.sh` braucht ein Fenster ab 99c×20c. Links stehen alle
Animationen mit Nummer, rechts spielt die markierte auf der Bühne.

| Taste         | Wirkung                                              |
|---------------|------------------------------------------------------|
| ↑ ↓           | Animation wählen, sie spielt sofort                  |
| Bild↑ Bild↓   | eine Seite weiter                                    |
| Nummer, Enter | zu dieser Animation springen                         |
| Enter         | noch einmal abspielen                                |
| O             | im Terminal geprüft an/aus, schreibt in catalog.txt und notes.md |
| S             | TAKO links oder rechts, gespiegelt                   |
| A             | Abstand zum Rand der Bühne, 0 bis 3                  |
| L             | Schleife an/aus                                      |
| Q             | beenden                                              |

In der Liste heißt ▲ zu überarbeiten und ✔ im Terminal geprüft. Die Zeile
„Anfang/Ende“ zeigt, ob die Animation mit Ready beginnt und endet. Danach mit
`./tools/tako_save.sh "Durchsicht"` speichern.

## Mit ChatGPT arbeiten

```bash
./tools/tako_package.sh --alle                       # Archiv in die Downloads
./tools/tako_package.sh --zurueck ~/Downloads/yawn.txt   # Ergebnis übernehmen
```

`--alle` packt alle Animationen ohne Häkchen in ein ZIP: je Animation ein
Unterordner mit `.txt`, `notes.md` und einer `TASK.md` mit genau einem
Auftrag. Der Auftrag kommt aus der `notes.md`: Abschnitt „Auftrag“ oder „Was
noch zu tun ist“ heißt ändern, „Offene Frage“ heißt erst dich fragen, sonst
nur ansehen und dich fragen.

1. Das Archiv bei ChatGPT hochladen und sagen: „Mach jetzt nur 01_…“.
2. Die zurückgegebene `.txt` herunterladen und mit `--zurueck` übernehmen.
   Das Werkzeug prüft sie sofort und legt sie an die richtige Stelle.
3. Im Playground ansehen, mit O abnehmen,
   `./tools/tako_save.sh "<Name> überarbeitet"`.

Was dich an einer Animation stört, schreibst du einfach als Abschnitt
`## Auftrag` in ihre `notes.md`. Beim nächsten Archiv ist es dabei.

## Stand am 2026-12-17

- 73 Animationen: 64 freigegeben, 7 zu überarbeiten, 2 Entwürfe
- 49 beginnen und enden schon richtig; für die übrigen freigegebenen gibt es
  Päckchen in `packages.md`
- Sneak, Spread, Clone, Muscle Flex und Swim sind gestrichen
- die alte Ablage mit Dropbox, Checkpoints und Projektgedächtnis bleibt als
  Archiv außerhalb dieses Repositorys

## Nächste Schritte

1. Die Päckchen in `packages.md` abarbeiten, eines pro Runde.
2. Die Fragen in Teil D von `packages.md` entscheiden.
3. Die 7 Animationen mit Status `ueberarbeiten` angehen.
4. TAKO in die Script-Sammlung einbauen, über ui.sh.
